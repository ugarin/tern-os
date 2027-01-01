import QtQuick 2.15

// On and off, spelled out, so nobody has to guess from the colour
Item {
    id: s

    property bool on: false

    signal toggled(bool v)

    implicitWidth: 62
    implicitHeight: 24
    activeFocusOnTab: true
    opacity: enabled ? 1 : 0.5
    Keys.onSpacePressed: toggled(!on)

    Rectangle {     // the slot
        anchors.fill: parent
        radius: height / 2
        border.width: s.activeFocus ? 2 : 1
        border.color: s.activeFocus ? Th.accent : Th.edge
        gradient: Gradient {
            GradientStop { position: 0; color: s.on ? Qt.darker(Th.good, 1.5) : Th.dark ? "#161819" : "#aeb6bd" }
            GradientStop { position: 1; color: s.on ? Qt.lighter(Th.good, 1.25) : Th.dark ? "#34383b" : "#eef1f3" }
        }
    }
    Text {
        x: s.on ? 9 : s.width - width - 9
        anchors.verticalCenter: parent.verticalCenter
        text: s.on ? "ON" : "OFF"
        color: s.on ? "white" : Th.dim
        font.family: Th.face
        font.pixelSize: 10
        font.bold: true
    }
    Gel {
        y: 2
        x: s.on ? s.width - width - 2 : 2
        width: 26
        height: 20

        Behavior on x { NumberAnimation { duration: 130 * Th.t; easing.type: Easing.OutCubic } }
    }
    MouseArea {
        anchors.fill: parent
        onClicked: s.toggled(!s.on)
    }
}
