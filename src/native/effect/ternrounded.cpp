// Tern OS: antialiased rounded corners + hairline outline. GPL-3.0-or-later
#include <kwinoffscreeneffect.h>
#include <kwineffects.h>
#include <kwinglutils.h>
#include <kwinglplatform.h>
#include <KConfigGroup>
#include <KSharedConfig>
#include <QSet>
namespace KWin {
static const char* FRAG = R"(
uniform sampler2D sampler;
uniform vec4 modulation;
uniform float saturation;
uniform vec4 geo;      // expanded size (w,h), frame offset inside it (x,y)
uniform vec4 frame;    // frame size (w,h), radius, outline strength
varying vec2 texcoord0;
void main() {
    vec4 c = texture2D(sampler, texcoord0);
    vec2 p = vec2(texcoord0.x, 1.0 - texcoord0.y) * geo.xy - geo.zw - frame.xy * 0.5;
    vec2 q = abs(p) - frame.xy * 0.5;
    if (q.x < 0.5 && q.y < 0.5) {
        vec2 k = q + vec2(frame.z);
        float d = length(max(k, 0.0)) + min(max(k.x, k.y), 0.0) - frame.z;
        float a = clamp(0.5 - d, 0.0, 1.0);
        float line = clamp(1.0 - abs(d + 0.8), 0.0, 1.0) * frame.w;
        c.rgb = mix(c.rgb, vec3(1.0) * c.a, line);
        // outside the curve, continue the shadow that sits just past the frame
        if (a < 1.0) {
            vec2 h = frame.xy * 0.5 + 4.0, o = geo.zw + frame.xy * 0.5;
            vec2 v1 = (vec2(p.x, sign(p.y) * h.y) + o) / geo.xy, v2 = (vec2(sign(p.x) * h.x, p.y) + o) / geo.xy;
            vec4 sh = max(texture2D(sampler, vec2(v1.x, 1.0 - v1.y)), texture2D(sampler, vec2(v2.x, 1.0 - v2.y)));
            c = mix(vec4(0.0, 0.0, 0.0, min(sh.a, 0.40)), c, a);
        }
    }
    float g = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
    c.rgb = mix(vec3(g), c.rgb, saturation);
    gl_FragColor = c * modulation;
}
)";
static const char* FRAG_CORE_HEAD = "#version 140\nin vec2 texcoord0;\nout vec4 fragColor;\n";
class RoundedEffect : public OffscreenEffect {
    Q_OBJECT
public:
    RoundedEffect()
    {
        QByteArray f(FRAG);
        const bool gles = GLPlatform::instance()->isGLES();
        const bool core = !gles && GLPlatform::instance()->glslVersion() >= kVersionNumber(1, 40);
        if (core) {
            f.replace("varying vec2 texcoord0;\n", "");
            f.replace("texture2D", "texture");
            f.replace("gl_FragColor", "fragColor");
            f.prepend(FRAG_CORE_HEAD);
        } else if (gles)
            f.prepend("precision highp float;\n");
        m_shader = ShaderManager::instance()->generateCustomShader(ShaderTrait::MapTexture, QByteArray(), f);
        if (!m_shader || !m_shader->isValid()) {
            qWarning("tern: rounded corner shader failed");
            return;
        }
        m_geo = m_shader->uniformLocation("geo");
        m_frame = m_shader->uniformLocation("frame");
        reconfigure(ReconfigureAll);
        connect(effects, &EffectsHandler::windowAdded, this, &RoundedEffect::watch);
        connect(effects, &EffectsHandler::windowDeleted, this, [this](EffectWindow* w) {
            m_on.remove(w);
            m_max.remove(w);
        });
        connect(effects, &EffectsHandler::windowFullScreenChanged, this, &RoundedEffect::refresh);
        connect(effects, &EffectsHandler::windowMaximizedStateChanged, this,
            [this](EffectWindow* x, bool h, bool v) {
                m_max[x] = h && v;
                refresh(x);
            });
        connect(effects, &EffectsHandler::windowFrameGeometryChanged, this,
            [this](EffectWindow* x) { refresh(x); });
        for (auto w : effects->stackingOrder())
            watch(w);
    }
    static bool supported() { return OffscreenEffect::supported(); }
    void reconfigure(ReconfigureFlags) override
    {
        auto c = KSharedConfig::openConfig(QStringLiteral("ternrc"));
        c->reparseConfiguration();
        m_radius = c->group("Decoration").readEntry("Radius", 12.0);
        for (auto w : effects->stackingOrder())
            refresh(w);
        effects->addRepaintFull();
    }
    int requestedEffectChainPosition() const override { return 97; }
    bool isActive() const override { return !m_on.isEmpty(); }
    void prePaintWindow(EffectWindow* w, WindowPrePaintData& data, std::chrono::milliseconds t) override
    { // the corners are see-through, so whatever is under them has to be painted
        if (m_on.contains(w)) {
            const QRect f = w->frameGeometry().toAlignedRect();
            const int r = int(m_radius) + 1;
            for (const QPoint& p : { f.topLeft(), QPoint(f.right() + 1 - r, f.y()),
                     QPoint(f.x(), f.bottom() + 1 - r), QPoint(f.right() + 1 - r, f.bottom() + 1 - r) })
                data.opaque -= QRect(p, QSize(r, r));
        }
        effects->prePaintWindow(w, data, t);
    }

protected:
    void drawWindow(EffectWindow* w, int mask, const QRegion& region, WindowPaintData& data) override
    {
        if (m_on.contains(w)) {
            const QRectF e = w->expandedGeometry(), f = w->frameGeometry();
            ShaderBinder b(m_shader.get());
            m_shader->setUniform(m_geo, QVector4D(e.width(), e.height(), f.x() - e.x(), f.y() - e.y()));
            m_shader->setUniform(m_frame, QVector4D(f.width(), f.height(), m_radius, 0.16));
        }
        OffscreenEffect::drawWindow(w, mask, region, data);
    }

private:
    void watch(EffectWindow* w) { refresh(w); }
    void refresh(EffectWindow* w)
    {
        if (!m_shader || !m_shader->isValid())
            return;
        const QRectF g = w->frameGeometry(), a = effects->clientArea(MaximizeArea, w);
        const bool full = g.width() >= a.width() && g.height() >= a.height();
        const bool want = m_radius > 0 && w->isManaged() && !w->isDeleted()
            && (w->isNormalWindow() || w->isDialog() || w->isUtility()) && !w->isFullScreen() && !full
            && !m_max.value(w) && w->width() > 60 && w->height() > 40
            && (w->hasDecoration() || w->windowClass().contains(QLatin1String("firefox"), Qt::CaseInsensitive)
                || w->windowClass().contains(QLatin1String("thunderbird"), Qt::CaseInsensitive));
        if (want == m_on.contains(w))
            return;
        if (want) {
            redirect(w);
            setShader(w, m_shader.get());
            m_on.insert(w);
        } else {
            unredirect(w);
            m_on.remove(w);
        }
        w->addRepaintFull();
    }
    std::unique_ptr<GLShader> m_shader;
    int m_geo = -1, m_frame = -1;
    double m_radius = 12;
    QSet<EffectWindow*> m_on;
    QHash<EffectWindow*, bool> m_max;
};
KWIN_EFFECT_FACTORY_SUPPORTED(RoundedEffect, "metadata.json", return RoundedEffect::supported();)
}
#include "ternrounded.moc"
