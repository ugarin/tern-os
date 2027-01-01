// Tern OS "liquid glass": refraction + specular rim behind docks and popups. GPL-3.0-or-later
#include <kwineffects.h>
#include <kwinglplatform.h>
#include <kwingltexture.h>
#include <kwinglutils.h>
#include <KConfigGroup>
#include <KSharedConfig>
#include <QHash>
#include <xcb/xcb.h>
namespace KWin {
static const char* SRC = R"(
uniform sampler2D sampler;
uniform vec4 box;     // shape rect inside the captured area: x,y,w,h (px, y down)
uniform vec4 cap;     // captured size w,h ; corner radius ; strength
uniform vec4 look;    // gloss, tint, edge mask (0 = floating, 1 = top bar), tint brightness
varying vec2 texcoord0;
float sdf(vec2 p, vec2 h, float r) { vec2 q = abs(p) - h + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
vec3 back(vec2 p) { vec2 u = clamp(p / cap.xy, vec2(0.002), vec2(0.998)); return texture2D(sampler, vec2(u.x, 1.0 - u.y)).rgb; }
void main() {
    vec2 px = texcoord0 * cap.xy, c = box.xy + box.zw * 0.5, p = px - c, h = box.zw * 0.5; float r = cap.z;
    if (look.z > 0.5) { h += vec2(60.0, 30.0); p.y += 30.0; }
    float d = sdf(p, h, r); if (d > 0.5) discard;
    vec2 e = vec2(1.0, 0.0);
    vec2 n = normalize(vec2(sdf(p + e.xy, h, r) - sdf(p - e.xy, h, r), sdf(p + e.yx, h, r) - sdf(p - e.yx, h, r)) + 1e-5);
    // the edge is a quarter-round lens: flat in the middle, steep at the rim
    float zone = min(30.0, min(h.x, h.y) * 0.9), t = clamp(1.0 + d / zone, 0.0, 1.0);
    float bend = (1.0 - sqrt(max(1.0 - t * t, 0.0))) * 46.0 * cap.w, split = 0.07 + 0.07 * t;
    vec3 col = vec3(back(px - n * bend * (1.0 + split)).r, back(px - n * bend).g, back(px - n * bend * (1.0 - split)).b);
    float lum = dot(col, vec3(0.3, 0.59, 0.11));
    col = mix(vec3(lum), col, 1.45);                                                    // colour pools inside the glass
    vec3 base = vec3(look.w);
    col = mix(col, base, look.y * (1.0 - 0.45 * t));                                    // tint, thinner towards the rim
    float y = (px.y - box.y) / box.w;
    col += look.x * 0.16 * smoothstep(0.55, 0.0, y) * (1.0 - 0.6 * t);                  // light from above
    vec2 L = normalize(vec2(-0.55, -0.85)); float s = dot(n, L);
    float rim = smoothstep(-1.9, -0.5, d) * smoothstep(0.6, -0.4, d);                   // a hair-thin bright line
    float halo = smoothstep(-9.0, -1.0, d) * smoothstep(0.5, -0.5, d);                  // and the glow just inside it
    float hit = pow(max(s, 0.0), 1.6) + 0.75 * pow(max(-s, 0.0), 2.4);
    col += rim * (0.85 * hit + 0.16) + halo * 0.16 * hit;
    col -= (1.0 - hit) * halo * 0.07;                                                   // the unlit sides fall off a little
    float a = clamp(0.5 - d, 0.0, 1.0);
    gl_FragColor = vec4(min(col, 1.0) * a, a);
}
)";
class GlassEffect : public Effect {
    Q_OBJECT
public:
    GlassEffect()
    {
        QByteArray f(SRC);
        const bool gles = GLPlatform::instance()->isGLES();
        if (!gles && GLPlatform::instance()->glslVersion() >= kVersionNumber(1, 40)) {
            f.replace("varying vec2 texcoord0;\n", "");
            f.replace("texture2D", "texture");
            f.replace("gl_FragColor", "fragColor");
            f.prepend("#version 140\nin vec2 texcoord0;\nout vec4 fragColor;\n");
        } else if (gles)
            f.prepend("precision highp float;\n");
        m_shader = ShaderManager::instance()->generateCustomShader(ShaderTrait::MapTexture, QByteArray(), f);
        m_ok = m_shader && m_shader->isValid();
        if (!m_ok) {
            qWarning("tern: glass shader failed");
            return;
        }
        m_box = m_shader->uniformLocation("box");
        m_cap = m_shader->uniformLocation("cap");
        m_look = m_shader->uniformLocation("look");
        if (auto c = effects->xcbConnection()) {
            const QByteArray n("_KDE_NET_WM_BLUR_BEHIND_REGION");
            auto* r = xcb_intern_atom_reply(c, xcb_intern_atom(c, false, n.size(), n.constData()), nullptr);
            if (r) {
                m_atom = r->atom;
                free(r);
            }
        }
        reconfigure(ReconfigureAll);
        connect(effects, &EffectsHandler::windowAdded, this, &GlassEffect::add);
        connect(
            effects, &EffectsHandler::windowDeleted, this, [this](EffectWindow* w) { m_shape.remove(w); });
        connect(effects, &EffectsHandler::propertyNotify, this, [this](EffectWindow* w, long a) {
            if (w && a == long(m_atom))
                read(w);
        });
        connect(effects, &EffectsHandler::windowFrameGeometryChanged, this, [this](EffectWindow* w) {
            if (m_shape.contains(w))
                read(w);
        });
        connect(effects, &EffectsHandler::windowDamaged, this, [this](EffectWindow* w) { touch(w); });
        for (auto w : effects->stackingOrder())
            add(w);
    }
    static bool supported() { return effects->isOpenGLCompositing(); }
    void reconfigure(ReconfigureFlags) override
    {
        auto c = KSharedConfig::openConfig(QStringLiteral("ternrc"));
        c->reparseConfiguration();
        auto g = c->group("Glass");
        m_strength = g.readEntry("Refraction", 1.0);
        m_gloss = g.readEntry("Gloss", 0.6);
        m_tint = g.readEntry("Tint", 0.35);
        m_bare = g.readEntry("Plastic", false);
        auto k = KSharedConfig::openConfig(QStringLiteral("kdeglobals"));
        k->reparseConfiguration();
        m_dark = k->group("Colors:Window").readEntry("BackgroundNormal", QColor(240, 240, 240)).lightness() < 128;
        effects->addRepaintFull();
    }
    int requestedEffectChainPosition() const override
    {
        return 90;
    } // after blur, so we bend the blurred background
    bool isActive() const override { return m_ok && !m_shape.isEmpty() && !effects->isScreenLocked(); }
    void drawWindow(EffectWindow* w, int mask, const QRegion& region, WindowPaintData& data) override
    {
        auto it = m_shape.constFind(w);
        if (it != m_shape.constEnd() && !it->isEmpty()
            && !(mask & (PAINT_WINDOW_TRANSFORMED | PAINT_SCREEN_TRANSFORMED)) && data.opacity() > .05)
            glass(w, *it, region, data);
        effects->drawWindow(w, mask, region, data);
    }

private:
    static bool wants(EffectWindow* w)
    {
        return w->isDock() || w->isPopupWindow() || w->isTooltip() || w->isNotification()
            || w->isCriticalNotification() || w->isOnScreenDisplay() || w->isAppletPopup()
            || w->windowClass().contains(QLatin1String("plasmashell"));
    }
    void add(EffectWindow* w)
    {
        if (wants(w) && !w->isDesktop()) {
            m_shape.insert(w, QRect());
            read(w);
        }
    }
    void read(EffectWindow* w)
    {
        if (!m_atom || !m_shape.contains(w))
            return;
        const QByteArray v = w->readProperty(m_atom, XCB_ATOM_CARDINAL, 32);
        QRect r;
        const auto* c = reinterpret_cast<const uint32_t*>(v.constData());
        for (int i = 0; i + 3 < int(v.size() / sizeof(uint32_t)); i += 4)
            r |= QRect(int(c[i]), int(c[i + 1]), int(c[i + 2]), int(c[i + 3]));
        m_shape[w] = r;
        w->addRepaintFull();
    }
    void touch(EffectWindow* src)
    { // partial repaints under glass would leave stale refraction: repaint the whole pane
        if (m_busy)
            return;
        m_busy = true;
        for (auto it = m_shape.cbegin(); it != m_shape.cend(); ++it)
            if (!it->isEmpty()) {
                const QRect g = it->translated(it.key()->pos().toPoint()).adjusted(-2, -2, 2, 2);
                if (it.key() == src || src->expandedGeometry().toAlignedRect().intersects(g))
                    effects->addRepaint(g);
            }
        m_busy = false;
    }
    void glass(EffectWindow* w, const QRect& shape, const QRegion& region, const WindowPaintData& data)
    {
        const QRect vp = effects->renderTargetRect();
        const qreal sc = effects->renderTargetScale();
        const QRect box = shape.translated(w->pos().toPoint()),
                    cap = box.adjusted(-30, -30, 30, 30).intersected(vp);
        if (cap.isEmpty() || (region != infiniteRegion() && !region.intersects(box)))
            return;
        const QSize px = cap.size() * sc;
        if (!m_tex || m_tex->width() < px.width() || m_tex->height() < px.height()
            || m_tex->width() > px.width() * 3 + 64 || m_size != px) {
            m_tex.reset(new GLTexture(GL_RGBA8, px));
            m_tex->setFilter(GL_LINEAR);
            m_tex->setWrapMode(GL_CLAMP_TO_EDGE);
            m_size = px;
        }
        m_tex->bind();
        glCopyTexSubImage2D(GL_TEXTURE_2D, 0, 0, 0, int((cap.x() - vp.x()) * sc),
            int((vp.y() + vp.height() - cap.y() - cap.height()) * sc), px.width(), px.height());
        const bool bar = w->isDock() && box.width() >= vp.width() - 4;
        const float rad = bar ? 0 : (w->isDock() ? qMin(20.f, box.height() / 2.f) : w->isTooltip() ? 11 : 22);
        ShaderBinder b(m_shader.get());
        QMatrix4x4 mvp = data.projectionMatrix();
        m_shader->setUniform(GLShader::ModelViewProjectionMatrix, mvp);
        m_shader->setUniform(
            m_box, QVector4D(box.x() - cap.x(), box.y() - cap.y(), box.width(), box.height()));
        m_shader->setUniform(m_cap, QVector4D(cap.width(), cap.height(), rad, m_strength * (bar ? .5 : 1)));
        m_shader->setUniform(m_look,
            QVector4D(
                bar ? 0.f : m_gloss * (w->isDock() && box.height() < 48 ? .45f : 1.f), m_bare ? .03f : w->isDock() ? .04f + .86f * m_tint : .30f + .66f * m_tint, // menus hold text, so they start milkier
               
                bar ? 1 : 0, m_dark ? .13f : .97f));
        const float x1 = cap.x() * sc, y1 = cap.y() * sc, x2 = x1 + px.width(), y2 = y1 + px.height();
        QVector<float> v { x1, y1, x2, y1, x1, y2, x2, y1, x2, y2, x1, y2 },
            t { 0, 0, 1, 0, 0, 1, 1, 0, 1, 1, 0, 1 };
        GLVertexBuffer* vbo = GLVertexBuffer::streamingBuffer();
        vbo->reset();
        vbo->setData(6, 2, v.constData(), t.constData());
        glEnable(GL_BLEND);
        glBlendFunc(GL_ONE, GL_ONE_MINUS_SRC_ALPHA);
        if (region != infiniteRegion())
            vbo->render(region & cap, GL_TRIANGLES, true);
        else
            vbo->render(GL_TRIANGLES);
        glDisable(GL_BLEND);
        m_tex->unbind();
    }
    std::unique_ptr<GLShader> m_shader;
    std::unique_ptr<GLTexture> m_tex;
    QSize m_size;
    bool m_ok = false, m_busy = false;
    int m_box = -1, m_cap = -1, m_look = -1;
    xcb_atom_t m_atom = 0;
    float m_strength = 1, m_gloss = .6, m_tint = .35;
    bool m_dark = false, m_bare = false; // bare: the theme brings its own colour (jelly, metal)
    QHash<EffectWindow*, QRect> m_shape;
};
KWIN_EFFECT_FACTORY_SUPPORTED(GlassEffect, "metadata.json", return GlassEffect::supported();)
}
#include "ternglass.moc"
