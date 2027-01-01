import QtQuick 2.15

Item {
    id: s

    property real size: 20
    property color color: Th.accent

    width: size
    height: size

    Repeater {
        model: 8

        Rectangle {
            width: s.size * 0.15
            height: s.size * 0.28
            radius: width / 2
            color: s.color
            opacity: (index + 1) / 8
            x: s.size / 2 - width / 2
            y: 0

            transform: Rotation {
                origin.x: s.size * 0.075
                origin.y: s.size / 2
                angle: index * 45
            }

        }

    }

    Timer {
        property int n: 0

        interval: 90
        repeat: true
        running: s.visible
        onTriggered: {
            n = (n + 1) % 8;
            s.rotation = n * 45;
        }
    }

}
