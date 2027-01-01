import QtQuick 2.15
import org.kde.plasma.core 2.0 as PlasmaCore

Tile {
    id: t

    property date now: new Date()
    readonly property real d: Math.min(inner2.width, inner2.height)

    PlasmaCore.DataSource {
        engine: "time"
        connectedSources: ["Local"]
        interval: t.lively ? 1000 : 10000   // no second hand on slow PCs
        onNewData: t.now = new Date()
    }

    Item {
        id: inner2

        width: t.wide ? parent.height : parent.width
        height: parent.height

        Rectangle {
            id: face

            anchors.centerIn: parent
            width: t.d
            height: t.d
            radius: width / 2
            color: t.faint
        }

        Repeater {
            model: 12

            Item {
                anchors.centerIn: parent
                width: t.d
                height: t.d
                rotation: index * 30

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 5 * t.u
                    width: (index % 3 ? 2 : 3.4) * t.u
                    height: (index % 3 ? 6 : 10) * t.u
                    radius: width / 2
                    color: index % 3 ? t.dim : t.ink
                }

            }

        }

        Hand {
            len: t.d * 0.25
            thick: 5.5 * t.u
            ang: (t.now.getHours() % 12) * 30 + t.now.getMinutes() / 2
        }

        Hand {
            len: t.d * 0.38
            thick: 4 * t.u
            ang: t.now.getMinutes() * 6 + t.now.getSeconds() / 10
        }

        Hand {
            len: t.d * 0.41
            thick: 1.8 * t.u
            tail: 10 * t.u
            visible: t.lively
            col: "#d92b20"
            ang: t.now.getSeconds() * 6
        }

        Rectangle {
            anchors.centerIn: parent
            width: 8 * t.u
            height: width
            radius: width / 2
            color: "#db705d"
        }

        component Hand: Item {
            property real len
            property real thick
            property color col: t.ink
            property real ang
            property real tail: 0

            anchors.centerIn: parent
            width: 2
            height: 2
            rotation: ang

            Rectangle {
                antialiasing: true
                x: 1 - width / 2
                y: 1 - len
                width: thick
                height: len + tail
                radius: width / 2
                color: col
            }

        }

    }

    Column {
        visible: t.wide
        anchors.left: inner2.right
        anchors.leftMargin: 18 * t.u
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        Text {
            text: Qt.formatTime(t.now, /ap/i.test(Qt.locale().timeFormat(Locale.ShortFormat)) ? "h:mm AP" : "HH:mm")
            color: t.ink
            font.pixelSize: 38 * t.u
            font.weight: Font.Bold
            width: parent.width
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 10
        }

        Text {
            text: Qt.formatDate(t.now, "dddd")
            color: "#db705d"
            font.pixelSize: 16 * t.u
            font.weight: Font.DemiBold
        }

        Text {
            text: Qt.formatDate(t.now, "d MMMM yyyy")
            color: t.dim
            font.pixelSize: 14 * t.u
        }

    }

}
