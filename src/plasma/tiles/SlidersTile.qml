import QtQuick 2.15
import org.kde.plasma.core 2.0 as PlasmaCore

// Volume and brightness, always within reach
Tile {
    id: t
    property var st: ({ vol: 50, mute: false, bri: 100 })

    PlasmaCore.DataSource {
        id: shell
        engine: "executable"
        onNewData: {
            disconnectSource(sourceName)
            var text = data["stdout"]
            if (text && text.charAt(0) === "{" && !vol.held && !bri.held) t.st = JSON.parse(text)
        }
    }
    HoverHandler { onHoveredChanged: if (hovered) shell.connectSource("tern-cc state") }
    Timer { interval: 30000; repeat: true; running: true; triggeredOnStart: true; onTriggered: shell.connectSource("tern-cc state") }

    component Slide: Item {
        id: s
        property real value
        property string icon
        property string key
        property real shown: value
        readonly property bool held: area.pressed
        onValueChanged: if (!held) shown = value

        Rectangle {
            id: track
            anchors.fill: parent
            radius: 14 * t.u
            color: t.faint
            clip: true
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: parent.height * s.shown / 100
                radius: 14 * t.u
                color: t.accent
                Behavior on height { NumberAnimation { duration: 90 } }
            }
        }
        PlasmaCore.IconItem {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 10 * t.u
            width: 20 * t.u
            height: width
            source: s.icon
            colorGroup: s.shown > 22 ? PlasmaCore.Theme.ComplementaryColorGroup : PlasmaCore.Theme.NormalColorGroup
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 9 * t.u
            text: Math.round(s.shown)
            color: s.shown > 88 ? "white" : t.ink
            font.pixelSize: 12 * t.u
            font.weight: Font.DemiBold
        }
        MouseArea {
            id: area
            anchors.fill: parent
            preventStealing: true
            function go(y) {
                s.shown = Math.max(0, Math.min(100, Math.round((1 - y / height) * 100)))
                if (!send.running) send.start()
            }
            onPressed: go(mouse.y)
            onPositionChanged: if (pressed) go(mouse.y)
            onWheel: {
                s.shown = Math.max(0, Math.min(100, s.shown + (wheel.angleDelta.y > 0 ? 5 : -5)))
                send.restart()
            }
        }
        Timer { id: send; interval: 80; onTriggered: shell.connectSource("tern-cc set " + s.key + " " + Math.round(s.shown)) }
    }
    Row {
        anchors.fill: parent
        spacing: 12 * t.u
        Slide { id: vol; width: (parent.width - parent.spacing) / 2; height: parent.height; key: "vol"; value: t.st.mute ? 0 : t.st.vol; icon: value > 0 ? "tern-sym-vol" : "tern-sym-mute" }
        Slide { id: bri; width: (parent.width - parent.spacing) / 2; height: parent.height; key: "bri"; value: t.st.bri; icon: "tern-sym-bright" }
    }
}
