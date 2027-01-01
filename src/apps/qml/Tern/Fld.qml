import QtQuick 2.15
import QtQuick.Controls 2.15

TextField {
    id: f

    implicitHeight: 28
    implicitWidth: 240
    leftPadding: 9
    rightPadding: 9
    font.family: Th.face
    font.pixelSize: 13
    color: Th.ink
    placeholderTextColor: Th.dim
    selectByMouse: true
    selectionColor: Th.accent
    verticalAlignment: Text.AlignVCenter

    background: Rectangle {
        radius: 3
        color: Th.well
        border.width: 1
        border.color: Th.edge

        Rectangle {     // sunk into the page
            x: 1
            y: 1
            width: parent.width - 2
            height: 3
            gradient: Gradient {
                GradientStop { position: 0; color: "#2e000000" }
                GradientStop { position: 1; color: "#00000000" }
            }
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            radius: 5
            visible: f.activeFocus
            color: "transparent"
            border.width: 3
            border.color: Qt.rgba(Th.accent.r, Th.accent.g, Th.accent.b, 0.45)
        }
    }
}
