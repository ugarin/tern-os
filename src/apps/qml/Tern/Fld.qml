import QtQuick 2.15
import QtQuick.Controls 2.15

TextField {
    id: f

    implicitHeight: 38
    implicitWidth: 240
    leftPadding: 13
    rightPadding: 13
    font.family: "IBM Plex Sans"
    font.pixelSize: 14
    color: Th.ink
    placeholderTextColor: Th.dim
    selectByMouse: true
    selectionColor: Th.accent
    verticalAlignment: Text.AlignVCenter

    background: Rectangle {
        radius: 8
        color: Th.soft
        border.width: f.activeFocus ? 2 : 1
        border.color: f.activeFocus ? Th.accent : Th.line
    }

}
