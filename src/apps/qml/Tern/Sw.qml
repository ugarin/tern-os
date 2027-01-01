import QtQuick 2.15

Rectangle {
    id: s

    property bool on: false

    signal toggled(bool v)

    implicitWidth: 46
    implicitHeight: 28
    radius: 14
    color: on ? "#508f72" : (Th.dark ? "#4a5355" : "#d3dadc")
    activeFocusOnTab: true
    opacity: enabled ? 1 : 0.5
    border.width: activeFocus ? 2 : 0
    border.color: Th.accent
    Keys.onSpacePressed: toggled(!on)

    Rectangle {
        width: 24
        height: 24
        radius: 12
        y: 2
        x: s.on ? 20 : 2
        color: "white"

        Rectangle {
            anchors.fill: parent
            anchors.margins: -1
            z: -1
            radius: 13
            color: "#22000000"
        }

        Behavior on x {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }

        }

    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: s.toggled(!s.on)
    }

    Behavior on color {
        ColorAnimation {
            duration: 160
        }

    }

}
