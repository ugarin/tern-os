import QtQuick 2.15
import org.kde.plasma.core 2.0 as PlasmaCore

Tile {
    id: t

    property date now: new Date()
    readonly property int first: Qt.locale().firstDayOfWeek % 7
    readonly property int offset: (new Date(now.getFullYear(), now.getMonth(), 1).getDay() - first + 7) % 7
    readonly property int days: new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate()

    PlasmaCore.DataSource {
        engine: "time"
        connectedSources: ["Local"]
        interval: 60000
        intervalAlignment: PlasmaCore.Types.AlignToMinute
        onNewData: t.now = new Date()
    }

    Column {
        id: big

        visible: t.wide
        width: visible ? parent.width * 0.36 : 0
        anchors.verticalCenter: parent.verticalCenter

        Text {
            text: Qt.formatDate(t.now, "dddd")
            color: "#dd7764"
            font.pixelSize: 14 * t.u
            font.weight: Font.Bold
        }

        Text {
            text: t.now.getDate()
            color: t.ink
            font.pixelSize: 58 * t.u
            font.weight: Font.Light
        }

        Text {
            text: Qt.formatDate(t.now, "MMMM yyyy")
            color: t.dim
            font.pixelSize: 12 * t.u
        }

    }

    Column {
        anchors.right: parent.right
        width: parent.width - big.width
        height: parent.height
        spacing: 2 * t.u

        Text {
            id: mon

            visible: !t.wide
            text: Qt.formatDate(t.now, "MMMM").toUpperCase()
            color: "#dd7764"
            font.pixelSize: 11 * t.u
            font.weight: Font.Bold
            leftPadding: 4 * t.u
        }

        Grid {
            id: g

            readonly property real cw: width / 7
            readonly property real ch: (parent.height - (mon.visible ? mon.height + 2 : 0)) / 7

            columns: 7
            width: parent.width

            Repeater {
                model: 7

                Text {
                    width: g.cw
                    height: g.ch
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: Qt.locale().dayName((index + t.first) % 7, Locale.ShortFormat).charAt(0)
                    color: t.dim
                    font.pixelSize: 9.5 * t.u
                    font.weight: Font.Bold
                }

            }

            Repeater {
                model: 42

                Item {
                    readonly property int n: index - t.offset + 1
                    readonly property bool today: n === t.now.getDate()

                    width: g.cw
                    height: g.ch

                    Rectangle {
                        visible: parent.today
                        anchors.centerIn: parent
                        width: Math.min(g.cw, g.ch) * 1.12
                        height: width
                        radius: width / 2
                        color: "#dd7764"
                    }

                    Text {
                        anchors.centerIn: parent
                        text: parent.n > 0 && parent.n <= t.days ? parent.n : ""
                        color: parent.today ? "white" : ((index + t.first) % 7 === 0 || (index + t.first) % 7 === 6 ? t.dim : t.ink)
                        font.pixelSize: 10 * t.u
                        font.weight: parent.today ? Font.Bold : Font.Medium
                    }

                }

            }

        }

    }

}
