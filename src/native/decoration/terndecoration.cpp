// Tern OS window frame. GPL-3.0-or-later
#include <KDecoration2/DecoratedClient>
#include <KDecoration2/Decoration>
#include <KDecoration2/DecorationButton>
#include <KDecoration2/DecorationButtonGroup>
#include <KDecoration2/DecorationSettings>
#include <KDecoration2/DecorationShadow>
#include <KConfigGroup>
#include <KPluginFactory>
#include <KSharedConfig>
#include <QPainter>
#include <QPainterPath>
#include <QVariantAnimation>
#include <cmath>
using namespace KDecoration2;
static const int TITLE = 28;
static const qreal RADIUS = 8;

static QString buttonStyle()
{
    auto c = KSharedConfig::openConfig(QStringLiteral("ternrc"));
    c->reparseConfiguration();
    return c->group("Decoration").readEntry("Buttons", "gel");
}
static bool pinstripes()
{
    return KSharedConfig::openConfig(QStringLiteral("ternrc"))
        ->group("Decoration")
        .readEntry("Pinstripes", true);
}
static bool brushed()
{
    return KSharedConfig::openConfig(QStringLiteral("ternrc"))->group("Decoration").readEntry("Metal", false);
}
static bool flatStyle()
{
    auto c = KSharedConfig::openConfig(QStringLiteral("ternrc"));
    c->reparseConfiguration();
    return c->group("Decoration").readEntry("Buttons", "gel") == QLatin1String("flat");
}
static QString shortCaption(QString c)
{ // "Home — Dolphin" -> "Home": the program name behind an app is noise in a title bar
    static const QStringList names { "Dolphin", "Konsole", "Kate", "Gwenview", "Okular", "Elisa", "KCalc",
        "KolourPaint", "Ark", "Discover", "System Settings", "Filelight", "Kamoso", "Skanlite", "Spectacle",
        "KDE Partition Manager", "LibreOffice Writer", "LibreOffice Calc", "LibreOffice Impress",
        "LibreOffice Draw", "LibreOffice", "VLC media player", "Mozilla Thunderbird", "KeePassXC", "KFind" };
    for (const QString& dash : { QStringLiteral(" — "), QStringLiteral(" - "), QStringLiteral(" – ") }) {
        const int i = c.lastIndexOf(dash);
        if (i > 0 && names.contains(c.mid(i + dash.size()).trimmed()))
            return c.left(i);
    }
    return c;
}
class TernDecoration;
class TernButton : public DecorationButton {
    Q_OBJECT
public:
    TernButton(DecorationButtonType t, Decoration* d, QObject* parent)
        : DecorationButton(t, d, parent)
    {
        auto c = d->client().toStrongRef();
        m_flat = flatStyle();
        m_gel = buttonStyle() == QLatin1String("gel");
        const bool circle = !m_flat
            && (t == DecorationButtonType::Close || t == DecorationButtonType::Minimize
                || t == DecorationButtonType::Maximize);
        setGeometry(QRectF(0, 0, m_flat ? 44 : (circle ? 21 : 26), TITLE));
        connect(this, &DecorationButton::hoveredChanged, this, [this] { this->update(); });
        connect(c.data(), &DecoratedClient::iconChanged, this, [this] { this->update(); });
        if (t == DecorationButtonType::Minimize)
            setVisible(c->isMinimizeable());
        if (t == DecorationButtonType::Maximize)
            setVisible(c->isMaximizeable());
        if (t == DecorationButtonType::Close)
            setVisible(c->isCloseable());
        if (t == DecorationButtonType::ContextHelp)
            setVisible(c->providesContextHelp());
    }
    void paint(QPainter* p, const QRect&) override;

private:
    bool m_flat, m_gel;
};
class TernDecoration : public Decoration {
    Q_OBJECT
public:
    explicit TernDecoration(QObject* parent = nullptr, const QVariantList& args = QVariantList())
        : Decoration(parent, args)
    {
    }
    void init() override
    {
        auto c = client().toStrongRef();
        connect(c.data(), &DecoratedClient::widthChanged, this, &TernDecoration::relayout);
        connect(c.data(), &DecoratedClient::maximizedChanged, this, &TernDecoration::relayout);
        connect(c.data(), &DecoratedClient::captionChanged, this, [this] { update(titleBar()); });
        connect(c.data(), &DecoratedClient::activeChanged, this, [this] {
            update();
            updateShadow();
        });
        connect(c.data(), &DecoratedClient::paletteChanged, this, [this] {
            update();
            updateShadow();
        });
        auto s = settings();
        connect(s.data(), &DecorationSettings::reconfigured, this, &TernDecoration::rebuild);
        connect(s.data(), &DecorationSettings::decorationButtonsLeftChanged, this, &TernDecoration::rebuild);
        connect(s.data(), &DecorationSettings::decorationButtonsRightChanged, this, &TernDecoration::rebuild);
        rebuild();
        updateShadow();
    }
    QColor bg() const
    {
        auto c = client().toStrongRef();
        return c->color(c->isActive() ? ColorGroup::Active : ColorGroup::Inactive, ColorRole::TitleBar);
    }
    QColor fg() const
    {
        auto c = client().toStrongRef();
        return c->color(c->isActive() ? ColorGroup::Active : ColorGroup::Inactive, ColorRole::Foreground);
    }
    void paint(QPainter* p, const QRect&) override
    {
        auto c = client().toStrongRef();
        const bool max = c->isMaximized();
        p->setRenderHint(QPainter::Antialiasing);
        QPainterPath path;
        const QRectF r(rect());
        // without compositing there is no transparency, and round corners would turn black
        const qreal rad = max || !settings()->isAlphaChannelSupported() ? 0 : RADIUS;
        path.moveTo(0, TITLE);
        path.lineTo(0, rad);
        path.quadTo(0, 0, rad, 0);
        path.lineTo(r.width() - rad, 0);
        path.quadTo(r.width(), 0, r.width(), rad);
        path.lineTo(r.width(), TITLE);
        path.closeSubpath();
        if (max)
            p->fillRect(QRectF(0, 0, r.width(), TITLE), bg());
        else
            p->fillPath(path, bg());
        if (m_pin) { // brushed pinstripes with a glossy top half
            p->save();
            p->setClipPath(path);
            const bool dk = bg().lightness() < 128;
            p->setPen(Qt::NoPen);
            for (int y = 0; y < TITLE; y += 4)
                p->fillRect(
                    QRectF(0, y, r.width(), 2), dk ? QColor(255, 255, 255, 9) : QColor(40, 70, 130, 13));
            QLinearGradient g(0, 0, 0, TITLE);
            g.setColorAt(0, QColor(255, 255, 255, dk ? 46 : 190));
            g.setColorAt(.48, QColor(255, 255, 255, dk ? 12 : 40));
            g.setColorAt(.5, QColor(0, 0, 0, dk ? 0 : 10));
            g.setColorAt(1, QColor(0, 0, 0, dk ? 40 : 26));
            p->fillRect(QRectF(0, 0, r.width(), TITLE), g);
            p->fillRect(QRectF(0, TITLE - 1, r.width(), 1), QColor(0, 0, 0, dk ? 90 : 48));
            p->restore();
        }
        if (m_metal) { // brushed steel: fine horizontal scratches, always the same ones
            p->save();
            p->setClipPath(path);
            const bool dk = bg().lightness() < 128;
            QLinearGradient g(0, 0, 0, TITLE);
            g.setColorAt(0, dk ? QColor(110, 114, 118) : QColor(226, 228, 230));
            g.setColorAt(1, dk ? QColor(62, 65, 68) : QColor(168, 172, 176));
            p->fillRect(QRectF(0, 0, r.width(), TITLE), g);
            p->setRenderHint(QPainter::Antialiasing, false);
            quint32 seed = 12345;
            auto next = [&seed] { return (seed = seed * 1664525u + 1013904223u) >> 16; };
            for (int y = 0; y < TITLE; ++y)
                for (int i = 0; i < 9; ++i) {
                    const int x = int(next() % qMax(1u, quint32(r.width()))), w = 60 + int(next() % 260);
                    const int a = 8 + int(next() % 22);
                    p->fillRect(QRect(x - 80, y, w, 1), next() & 1 ? QColor(255, 255, 255, a) : QColor(0, 0, 0, a));
                }
            p->fillRect(QRectF(0, 0, r.width(), 1), QColor(255, 255, 255, 150));
            p->fillRect(QRectF(0, TITLE - 1, r.width(), 1), QColor(0, 0, 0, 90));
            p->setRenderHint(QPainter::Antialiasing);
            p->restore();
        }
        // caption, centred on the window, never under the buttons
        QFont f = settings()->font();
        f.setWeight(QFont::Bold);
        p->setFont(f);
        QColor t = fg();
        if (!c->isActive())
            t.setAlphaF(.62);
        const bool dark = bg().lightness() < 128;
        p->setPen(t);
        const qreal l = m_left ? m_left->geometry().right() + 10 : 10,
                    rt
            = m_right && !m_right->buttons().isEmpty() ? m_right->geometry().left() - 10 : r.width() - 10;
        const qreal side = qMax(l, r.width() - rt);
        QRectF cr(side, 0, r.width() - 2 * side, TITLE);
        int al = Qt::AlignCenter;
        const QFontMetricsF fm(f);
        const QString cap = shortCaption(c->caption());
        if (fm.horizontalAdvance(cap) > cr.width()) {
            cr = QRectF(l, 0, rt - l, TITLE);
            al = Qt::AlignVCenter | Qt::AlignLeft;
        }
        if (cr.width() > 24) { // engraved: a light line under dark letters, or the other way round
            p->setPen(dark ? QColor(0, 0, 0, 150) : QColor(255, 255, 255, 190));
            p->drawText(cr.translated(0, dark ? -1 : 1), al | Qt::TextSingleLine,
                fm.elidedText(cap, Qt::ElideRight, cr.width()));
            p->setPen(t);
            p->drawText(cr, al | Qt::TextSingleLine, fm.elidedText(cap, Qt::ElideRight, cr.width()));
        }
        if (m_left)
            m_left->paint(p, rect());
        if (m_right)
            m_right->paint(p, rect());
    }

private:
    void rebuild()
    {
        delete m_left;
        delete m_right;
        m_pin = pinstripes();
        m_metal = brushed();
        m_left = new DecorationButtonGroup(DecorationButtonGroup::Position::Left, this,
            [](DecorationButtonType t, Decoration* d, QObject* o) -> DecorationButton* {
                return new TernButton(t, d, o);
            });
        m_right = new DecorationButtonGroup(DecorationButtonGroup::Position::Right, this,
            [](DecorationButtonType t, Decoration* d, QObject* o) -> DecorationButton* {
                return new TernButton(t, d, o);
            });
        m_left->setSpacing(0);
        m_right->setSpacing(0);
        setBorders(QMargins(0, TITLE, 0, 0));
        relayout();
    }
    void relayout()
    {
        auto c = client().toStrongRef();
        setTitleBar(QRect(0, 0, size().width(), TITLE));
        const bool flat = flatStyle();
        if (m_left)
            m_left->setPos(QPointF(flat ? 0 : 9, 0));
        if (m_right)
            m_right->setPos(QPointF(size().width() - m_right->geometry().width() - (flat ? 0 : 9), 0));
        setResizeOnlyBorders(c->isMaximized() ? QMargins() : QMargins(6, 4, 6, 6));
        setOpaque(c->isMaximized());
        update();
    }
    void updateShadow()
    {
        auto c = client().toStrongRef();
        const bool active = c->isActive();
        static QSharedPointer<DecorationShadow> cache[2];
        auto& sh = cache[active];
        if (!sh) {
            const int pad = 56, inner = int(RADIUS) * 2 + 2, off = active ? 14 : 7, S = pad * 2 + inner;
            const qreal sigma = active ? 24 : 15, k = active ? .42 : .26;
            QImage img(S, S, QImage::Format_ARGB32_Premultiplied);
            img.fill(Qt::transparent);
            auto sd = [&](qreal x, qreal y, qreal dy) { // signed distance to the rounded window rect
                const qreal h = inner / 2., cx = std::abs(x - S / 2.) - (h - RADIUS),
                            cy = std::abs(y - S / 2. - dy) - (h - RADIUS);
                return std::hypot(qMax(cx, 0.), qMax(cy, 0.)) + qMin(qMax(cx, cy), 0.) - RADIUS;
            };
            for (int y = 0; y < S; ++y)
                for (int x = 0; x < S; ++x) {
                    const qreal d = qMax(0., sd(x + .5, y + .5, off)), e = qMax(0., sd(x + .5, y + .5, 1));
                    const qreal edge = qMin(1., qMin(qMin(x, S - 1 - x), qMin(y, S - 1 - y)) / 10.);
                    qreal a = k * std::exp(-d * d / (2 * sigma * sigma * .36)) * edge
                        + .20 * std::exp(-e * e / 3.);
                    if (sd(x + .5, y + .5, 0) < -1.)
                        a = 0;
                    img.setPixel(x, y, qRgba(0, 0, 0, int(qMin(1., a) * 255)));
                }
            sh = QSharedPointer<DecorationShadow>::create();
            sh->setPadding(QMargins(pad, pad, pad, pad));
            sh->setInnerShadowRect(QRect(S / 2 - 1, S / 2 - 1, 2, 2));
            sh->setShadow(img);
        }
        setShadow(sh);
    }
    bool m_pin = false, m_metal = false;
    DecorationButtonGroup *m_left = nullptr, *m_right = nullptr;
};
void TernButton::paint(QPainter* p, const QRect&)
{
    auto d = qobject_cast<TernDecoration*>(decoration().data());
    if (!d || !isVisible())
        return;
    auto c = d->client().toStrongRef();
    const QRectF g = geometry();
    const QPointF m = g.center();
    p->save();
    p->setRenderHint(QPainter::Antialiasing);
    const bool hov = isHovered(), prs = isPressed();
    const auto t = type();
    auto glyph = [&](qreal s, const QPen& pen) {
        p->setPen(pen);
        p->setBrush(Qt::NoBrush);
        if (t == DecorationButtonType::Close) {
            p->drawLine(m + QPointF(-s, -s), m + QPointF(s, s));
            p->drawLine(m + QPointF(s, -s), m + QPointF(-s, s));
        } else if (t == DecorationButtonType::Minimize)
            p->drawLine(m + QPointF(-s, 0), m + QPointF(s, 0));
        else if (t == DecorationButtonType::Maximize) {
            if (m_flat) {
                if (isChecked()) {
                    p->drawRoundedRect(QRectF(m.x() - s, m.y() - s + 2, 2 * s - 2, 2 * s - 2), 1.5, 1.5);
                    p->drawPolyline(QVector<QPointF> {
                        m + QPointF(-s + 2.5, -s), m + QPointF(s, -s), m + QPointF(s, s - 2.5) });
                } else
                    p->drawRoundedRect(QRectF(m.x() - s, m.y() - s, 2 * s, 2 * s), 1.5, 1.5);
            } else {
                p->drawLine(m + QPointF(-s, 0), m + QPointF(s, 0));
                if (!isChecked())
                    p->drawLine(m + QPointF(0, -s), m + QPointF(0, s));
            }
        }
    };
    const bool main = t == DecorationButtonType::Close || t == DecorationButtonType::Minimize
        || t == DecorationButtonType::Maximize;
    if (main && m_flat) {
        QColor fg = d->fg();
        if (hov) {
            const bool cl = t == DecorationButtonType::Close;
            QColor b = cl ? QColor(232, 53, 63) : fg;
            if (!cl)
                b.setAlphaF(prs ? .20 : .11);
            else
                fg = Qt::white;
            p->setPen(Qt::NoPen);
            p->setBrush(b);
            p->drawRoundedRect(g.adjusted(3, 4, -3, -4), 8, 8);
        }
        glyph(4.6, QPen(fg, 1.3, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    } else if (main) {
        QColor col = t == DecorationButtonType::Close ? QColor("#ff6159")
            : t == DecorationButtonType::Minimize     ? QColor("#ffbd2e")
                                                      : QColor("#2fcb55");
        const bool on = c->isActive() || hov;
        if (!on) {
            col = d->fg();
            col.setAlphaF(.22);
        }
        if (prs)
            col = col.darker(118);
        if (m_gel) { // a little glass bead: dark rim, glow from below, highlight on top
            const qreal R = 7.2;
            QRadialGradient body(m + QPointF(0, R * .75), R * 1.9);
            body.setColorAt(0, on ? col.lighter(150) : col);
            body.setColorAt(.55, col);
            body.setColorAt(1, on ? col.darker(165) : col);
            p->setPen(QPen(on ? col.darker(175) : QColor(120, 130, 150, 90), .9));
            p->setBrush(body);
            p->drawEllipse(m, R, R);
            QLinearGradient hi(m + QPointF(0, -R), m + QPointF(0, R * .1));
            hi.setColorAt(0, QColor(255, 255, 255, on ? 235 : 120));
            hi.setColorAt(1, QColor(255, 255, 255, on ? 25 : 10));
            p->setPen(Qt::NoPen);
            p->setBrush(hi);
            p->drawEllipse(QRectF(m.x() - R * .66, m.y() - R * .9, R * 1.32, R * .95));
        } else {
            p->setPen(QPen(on ? col.darker(116) : Qt::transparent, .8));
            p->setBrush(col);
            p->drawEllipse(m, 6.7, 6.7);
        }
        QColor ink(0, 0, 0, hov ? 175 : (on && !m_gel ? 95 : 0));
        glyph(2.7, QPen(ink, 1.5, Qt::SolidLine, Qt::RoundCap));
    } else {
        QColor fg = d->fg();
        if (hov || isChecked()) {
            QColor b = fg;
            b.setAlphaF(.12);
            p->setPen(Qt::NoPen);
            p->setBrush(b);
            p->drawRoundedRect(QRectF(m.x() - 11, m.y() - 11, 22, 22), 7, 7);
        }
        p->setPen(QPen(fg, 1.4, Qt::SolidLine, Qt::RoundCap));
        p->setBrush(Qt::NoBrush);
        switch (t) {
        case DecorationButtonType::Menu:
            c->icon().paint(p, QRectF(m.x() - 8, m.y() - 8, 16, 16).toRect());
            break;
        case DecorationButtonType::ApplicationMenu:
            for (int i = -1; i < 2; ++i)
                p->drawLine(m + QPointF(-5, i * 4), m + QPointF(5, i * 4));
            break;
        case DecorationButtonType::OnAllDesktops:
            p->setBrush(fg);
            p->drawEllipse(m, 2.6, 2.6);
            break;
        case DecorationButtonType::KeepAbove:
            p->drawPolyline(QVector<QPointF> { m + QPointF(-4, 2), m + QPointF(0, -2), m + QPointF(4, 2) });
            break;
        case DecorationButtonType::KeepBelow:
            p->drawPolyline(QVector<QPointF> { m + QPointF(-4, -2), m + QPointF(0, 2), m + QPointF(4, -2) });
            break;
        case DecorationButtonType::Shade:
            p->drawLine(m + QPointF(-4, -3), m + QPointF(4, -3));
            p->drawLine(m + QPointF(-4, 2), m + QPointF(4, 2));
            break;
        case DecorationButtonType::ContextHelp:
            p->drawText(QRectF(m.x() - 8, m.y() - 9, 16, 18), Qt::AlignCenter, QStringLiteral("?"));
            break;
        default:
            break;
        }
    }
    p->restore();
}
K_PLUGIN_FACTORY_WITH_JSON(TernDecorationFactory, "tern.json", registerPlugin<TernDecoration>();)
#include "terndecoration.moc"
