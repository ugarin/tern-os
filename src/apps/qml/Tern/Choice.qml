import QtQuick 2.15

// One line of a pick-one list
Rectangle {
    id: c
    property string label
    property string sub
    property bool on: false
    signal picked()

    width: parent ? parent.width : 400
    height: sub ? 50 : 36
    radius: 8
    color: m.containsMouse ? Th.soft : "transparent"

    Rectangle {
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 18
        radius: 9
        color: "transparent"
        border.width: c.on ? 6 : 2
        border.color: c.on ? Th.accent : Th.dim
        Behavior on border.width { NumberAnimation { duration: 120 } }
    }
    Column {
        x: 38
        width: parent.width - 46
        anchors.verticalCenter: parent.verticalCenter
        Tx { width: parent.width; text: c.label; elide: Text.ElideRight; wrapMode: Text.NoWrap }
        Tx { visible: c.sub !== ""; width: parent.width; text: c.sub; color: Th.dim; font.pixelSize: 12 }
    }
    MouseArea {
        id: m
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: c.picked()
    }
}
