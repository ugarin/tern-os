import QtQuick 2.15

Rectangle {
    id: c

    default property alias data_: col.data
    property alias spacing: col.spacing
    property real pad: 16

    width: parent ? parent.width : 400
    implicitHeight: col.implicitHeight + pad * 2
    radius: 12
    color: Th.card
    border.width: 1
    border.color: Th.line

    Column {
        id: col

        x: c.pad
        y: c.pad
        width: c.width - c.pad * 2
        spacing: 12
    }

}
