import QtQuick 2.15
import org.kde.plasma.core 2.0 as PlasmaCore

Item {
    id: tile

    property bool flat: false
    property bool glass: false // lock screen look
    property color c1: glass ? Qt.rgba(1, 1, 1, 0.2) : Qt.rgba(PlasmaCore.Theme.backgroundColor.r, PlasmaCore.Theme.backgroundColor.g, PlasmaCore.Theme.backgroundColor.b, 0.9)
    property color c2: glass ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(PlasmaCore.Theme.backgroundColor.r, PlasmaCore.Theme.backgroundColor.g, PlasmaCore.Theme.backgroundColor.b, 0.82)
    readonly property color baseInk: glass ? "white" : PlasmaCore.Theme.textColor
    property color ink: baseInk
    readonly property color dim: Qt.rgba(ink.r, ink.g, ink.b, 0.7)
    readonly property color faint: Qt.rgba(ink.r, ink.g, ink.b, 0.13)
    readonly property color accent: PlasmaCore.Theme.highlightColor
    readonly property real u: Math.min(height, width) / 160 // everything scales with the tile
    readonly property bool wide: width > height * 1.45
    default property alias content: inner.data
    property int delay: 0
    readonly property bool lively: PlasmaCore.Units.longDuration >= 130 && !flat
    property real base: 1

    scale: base * (hov.hovered && lively ? 1.022 : 1)
    Component.onCompleted: {
        if (lively) {
            opacity = delay ? 0 : 1;
            intro.start();
        }
    }

    HoverHandler {
        id: hov
    }

    SequentialAnimation {
        id: intro

        PauseAnimation {
            duration: tile.delay
        }

        ParallelAnimation {
            NumberAnimation {
                target: tile
                property: "base"
                from: 0.8
                to: 1
                duration: 420
                easing.type: Easing.OutBack
            }

            NumberAnimation {
                target: tile
                property: "opacity"
                from: 0
                to: 1
                duration: 260
            }

        }

    }

    // cheap soft shadow, no shaders needed
    Repeater {
        model: tile.glass || tile.flat ? 0 : 5

        Rectangle {
            anchors.fill: parent
            anchors.margins: -index * 1.6
            anchors.topMargin: -index * 1.1 + 2
            anchors.bottomMargin: -index * 2.2 - 2
            radius: 12 * tile.u + index * 1.6
            color: Qt.rgba(0, 0, 0, 0.028)
        }

    }

    Rectangle {
        anchors.fill: parent
        radius: 12 * tile.u
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.1)

        gradient: Gradient {
            GradientStop {
                position: 0
                color: tile.c1
            }

            GradientStop {
                position: 1
                color: tile.c2
            }

        }

    }

    Rectangle {     // light from above
        visible: !tile.flat
        x: 3
        y: 2
        width: parent.width - 6
        height: Math.min(parent.height * 0.36, 60 * tile.u)
        radius: 10 * tile.u
        gradient: Gradient {
            GradientStop { position: 0; color: tile.glass ? "#40ffffff" : PlasmaCore.Theme.backgroundColor.hslLightness < 0.5 ? "#30ffffff" : "#b3ffffff" }
            GradientStop { position: 1; color: "#05ffffff" }
        }
    }

    Item {
        id: inner

        anchors.fill: parent
        anchors.margins: 15 * tile.u
    }
    // specular rim, brighter where light would catch the glass

    Canvas {
        id: rim

        anchors.fill: parent
        antialiasing: true
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"), r = 12 * tile.u, g = c.createLinearGradient(0, 0, width, height);
            c.reset();
            g.addColorStop(0, "rgba(255,255,255,.85)");
            g.addColorStop(0.35, "rgba(255,255,255,.12)");
            g.addColorStop(0.7, "rgba(255,255,255,.08)");
            g.addColorStop(1, "rgba(255,255,255,.55)");
            c.strokeStyle = g;
            c.lineWidth = 1.4;
            c.beginPath();
            c.roundedRect(0.8, 0.8, width - 1.6, height - 1.6, r, r);
            c.stroke();
        }
    }

    Behavior on scale {
        enabled: !intro.running

        NumberAnimation {
            duration: 200
            easing.type: Easing.OutBack
        }

    }

}
