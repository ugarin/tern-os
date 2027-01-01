import QtQuick 2.15
import org.kde.plasma.core 2.0 as PlasmaCore
Item {
    id: tile
    property bool flat: false
    property bool glass: false                 // lock screen look
    property color c1: glass ? Qt.rgba(1,1,1,.20) : Qt.rgba(PlasmaCore.Theme.backgroundColor.r, PlasmaCore.Theme.backgroundColor.g, PlasmaCore.Theme.backgroundColor.b, .90)
    property color c2: glass ? Qt.rgba(1,1,1,.12) : Qt.rgba(PlasmaCore.Theme.backgroundColor.r, PlasmaCore.Theme.backgroundColor.g, PlasmaCore.Theme.backgroundColor.b, .82)
    readonly property color baseInk: glass ? "white" : PlasmaCore.Theme.textColor
    property color ink: baseInk
    readonly property color dim: Qt.rgba(ink.r, ink.g, ink.b, .70)
    readonly property color faint: Qt.rgba(ink.r, ink.g, ink.b, .13)
    readonly property color accent: PlasmaCore.Theme.highlightColor
    readonly property real u: Math.min(height, width) / 160   // everything scales with the tile
    readonly property bool wide: width > height * 1.45
    default property alias content: inner.data
    property int delay: 0
    readonly property bool lively: PlasmaCore.Units.longDuration >= 130 && !flat
    HoverHandler { id: hov } scale: base * (hov.hovered && lively ? 1.022 : 1); property real base: 1
    Behavior on scale { enabled: !intro.running; NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
    SequentialAnimation { id: intro; PauseAnimation { duration: tile.delay } ParallelAnimation { NumberAnimation { target: tile; property: "base"; from: .8; to: 1; duration: 420; easing.type: Easing.OutBack } NumberAnimation { target: tile; property: "opacity"; from: 0; to: 1; duration: 260 } } }
    Component.onCompleted: if (lively) { opacity = delay ? 0 : 1; intro.start() }
    Repeater {                                  // cheap soft shadow, no shaders needed
        model: tile.glass || tile.flat ? 0 : 5
        Rectangle { anchors.fill: parent; anchors.margins: -index * 1.6; anchors.topMargin: -index * 1.1 + 2; anchors.bottomMargin: -index * 2.2 - 2; radius: 24 * tile.u + index * 1.6; color: Qt.rgba(0,0,0,.028) }
    }
    Rectangle {
        anchors.fill: parent; radius: 24 * tile.u
        gradient: Gradient { GradientStop { position: 0; color: tile.c1 } GradientStop { position: 1; color: tile.c2 } }
        border.width: 1; border.color: Qt.rgba(1,1,1,.10)
    }
    Item { id: inner; anchors.fill: parent; anchors.margins: 15 * tile.u }
    Canvas { // specular rim, brighter where light would catch the glass
        id: rim; anchors.fill: parent; antialiasing: true; onWidthChanged: requestPaint(); onHeightChanged: requestPaint()
        onPaint: { var c = getContext("2d"), r = 24*tile.u, g = c.createLinearGradient(0, 0, width, height); c.reset(); g.addColorStop(0, "rgba(255,255,255,.85)"); g.addColorStop(.35, "rgba(255,255,255,.12)"); g.addColorStop(.7, "rgba(255,255,255,.08)"); g.addColorStop(1, "rgba(255,255,255,.55)"); c.strokeStyle = g; c.lineWidth = 1.4; c.beginPath(); c.roundedRect(.8, .8, width-1.6, height-1.6, r, r); c.stroke() } }
}
