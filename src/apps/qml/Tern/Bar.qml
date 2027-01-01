import QtQuick 2.15

Rectangle {
    property real value: 0
    property color fill: Th.accent

    implicitHeight: 8
    radius: 4
    color: Th.soft

    Rectangle {
        width: Math.max(parent.value > 0 ? 8 : 0, parent.width * Math.min(1, parent.value))
        height: parent.height
        radius: 4
        color: parent.fill

        Behavior on width {
            NumberAnimation {
                duration: 400
                easing.type: Easing.OutCubic
            }

        }

    }

}
