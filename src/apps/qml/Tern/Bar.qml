import QtQuick 2.15

// Barber-pole progress bar. Set "busy" to make the stripes run.
Item {
    id: p

    property real value: 0
    property color fill: Th.accent
    property bool busy: false

    implicitHeight: 14

    Rectangle {     // the groove
        anchors.fill: parent
        radius: height / 2
        border.width: 1
        border.color: Th.edge
        gradient: Gradient {
            GradientStop { position: 0; color: Th.dark ? "#141617" : "#b9c0c6" }
            GradientStop { position: 1; color: Th.dark ? "#2c3033" : "#f3f5f7" }
        }
    }
    Item {
        x: 1
        y: 1
        width: p.value > 0 ? Math.max(height, (p.width - 2) * Math.min(1, p.value)) : 0
        height: p.height - 2
        clip: true

        Behavior on width { NumberAnimation { duration: 400 * Th.t; easing.type: Easing.OutCubic } }

        Gel {
            anchors.fill: parent
            tint: p.fill
            border.width: 0
        }
        Row {
            id: poles

            opacity: 0.16
            x: -24

            Repeater {
                model: Math.max(0, Math.ceil(p.width / 12) + 4)

                Rectangle {
                    width: 12
                    height: 24
                    y: -6
                    rotation: 28
                    antialiasing: true
                    color: index % 2 ? "transparent" : "white"
                }
            }
            NumberAnimation on x { running: p.busy && p.visible && Th.motion; from: -24; to: 0; duration: 700; loops: Animation.Infinite }
        }
    }
}
