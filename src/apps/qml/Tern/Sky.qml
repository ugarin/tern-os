import QtQuick 2.15

Item {
    id: root

    property bool day: true
    property string kind: "sun"
    property real s: width / 40
    property bool live: false

    Repeater {
        model: (root.kind === "sun") ? 8 : 0

        Item {
            id: ray

            property real spin: 0

            anchors.centerIn: parent
            rotation: index * 45 + spin

            Rectangle {
                x: -1.5 * s
                y: -19 * s
                width: 3 * s
                height: 6 * s
                radius: 1.5 * s
                color: "#e6b156"
            }

            NumberAnimation on spin {
                running: root.live && Th.motion
                from: 0
                to: 360
                duration: 24000
                loops: Animation.Infinite
            }

        }

    }

    Rectangle {
        visible: root.kind === "sun"
        anchors.centerIn: parent
        width: 20 * s
        height: width
        radius: width / 2
        color: "#e6b156"
    }

    Rectangle {
        visible: root.kind === "moon"
        anchors.centerIn: parent
        width: 24 * s
        height: width
        radius: width / 2
        color: "#f3d9ac"

        Rectangle {
            x: 13 * s
            y: 6 * s
            width: 4 * s
            height: width
            radius: width / 2
            color: "#d3b88a"
        }

        Rectangle {
            x: 6 * s
            y: 12 * s
            width: 5 * s
            height: width
            radius: width / 2
            color: "#d3b88a"
        }

    }

    Rectangle {
        visible: root.kind === "part"
        x: 20 * s
        y: 5 * s
        width: 16 * s
        height: width
        radius: width / 2
        color: root.day ? "#e6b156" : "#f3d9ac"
    }

    Item {
        visible: root.kind !== "sun" && root.kind !== "moon"
        y: root.kind === "cloud" || root.kind === "part" ? 3 * s : -3 * s

        Rectangle {
            x: 5 * s
            y: 17 * s
            width: 30 * s
            height: 13 * s
            radius: 6.5 * s
        }

        Rectangle {
            x: 10 * s
            y: 9 * s
            width: 16 * s
            height: width
            radius: width / 2
        }

        Rectangle {
            x: 20 * s
            y: 13 * s
            width: 12 * s
            height: width
            radius: width / 2
        }

    }

    Repeater {
        model: root.kind === "rain" || root.kind === "snow" ? 3 : 0

        Rectangle {
            x: (11 + index * 8) * s
            y: (31 + (index % 2) * 2) * s
            width: (root.kind === "snow" ? 3.6 : 2.4) * s
            height: (root.kind === "snow" ? 3.6 : 7) * s
            radius: width / 2
            color: root.kind === "snow" ? "white" : "#9ecce4"
            rotation: root.kind === "snow" ? 0 : 14
        }

    }

    Text {
        visible: root.kind === "storm"
        x: 15 * s
        y: 24 * s
        text: "⚡"
        color: "#e6b156"
        font.pixelSize: 13 * s
    }

}
