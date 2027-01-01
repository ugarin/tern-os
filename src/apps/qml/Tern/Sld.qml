import QtQuick 2.15
import QtQuick.Controls 2.15

Slider {
    id: s

    implicitWidth: 200
    implicitHeight: 28

    background: Rectangle {
        x: s.leftPadding
        y: s.topPadding + s.availableHeight / 2 - 3
        width: s.availableWidth
        height: 6
        radius: 3
        color: Th.hover

        Rectangle {
            width: s.visualPosition * parent.width
            height: 6
            radius: 3
            color: Th.accent
        }

    }

    handle: Rectangle {
        x: s.leftPadding + s.visualPosition * (s.availableWidth - width)
        y: s.topPadding + s.availableHeight / 2 - 11
        width: 22
        height: 22
        radius: 11
        color: "white"
        border.width: 1
        border.color: "#33000000"
    }

}
