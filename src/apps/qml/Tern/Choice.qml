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

    Gel {       // a proper radio button
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        tint: c.on ? Th.accent : "transparent"

        Rectangle {
            visible: c.on
            anchors.centerIn: parent
            width: 6
            height: 6
            radius: 3
            color: "#1a1a1a"
        }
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
