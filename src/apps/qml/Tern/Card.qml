import QtQuick 2.15

// A group box: white paper with a thin frame
Item {
    id: c

    default property alias data_: col.data
    property alias spacing: col.spacing
    property real pad: 14

    width: parent ? parent.width : 400
    implicitHeight: col.implicitHeight + pad * 2

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: 1
        anchors.bottomMargin: -1
        radius: 6
        color: Th.dark ? "#1affffff" : "#ffffff"
    }
    Rectangle {
        anchors.fill: parent
        radius: 6
        color: Th.card
        border.width: 1
        border.color: Th.dark ? "#1b1d1f" : "#b3bac0"
    }
    Column {
        id: col

        x: c.pad
        y: c.pad
        width: c.width - c.pad * 2
        spacing: 10
    }
}
