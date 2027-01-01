import QtQuick 2.15
import QtQuick.Controls 2.15

Slider {
    id: s

    implicitWidth: 200
    implicitHeight: 26

    background: Item {
        x: s.leftPadding
        y: s.topPadding + s.availableHeight / 2 - 4
        width: s.availableWidth
        height: 8

        Rectangle {
            anchors.fill: parent
            radius: 4
            border.width: 1
            border.color: Th.edge
            gradient: Gradient {
                GradientStop { position: 0; color: Th.dark ? "#141617" : "#b4bcc3" }
                GradientStop { position: 1; color: Th.dark ? "#303437" : "#f2f4f6" }
            }
        }
        Gel {
            width: Math.max(8, s.visualPosition * parent.width)
            height: 8
            tint: Th.accent
        }
    }

    handle: Item {
        x: s.leftPadding + s.visualPosition * (s.availableWidth - width)
        y: s.topPadding + s.availableHeight / 2 - 9
        width: 19
        height: 19

        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 2
            anchors.bottomMargin: -2
            radius: 10
            color: "#33000000"
        }
        Gel {
            anchors.fill: parent
            tint: s.pressed ? Th.accent : "transparent"
        }
    }
}
