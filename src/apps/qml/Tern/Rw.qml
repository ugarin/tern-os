import QtQuick 2.15

Item {
    id: r

    property string title
    property string sub
    property string icon
    default property alias data_: right.data

    width: parent ? parent.width : 400
    implicitHeight: Math.max(44, t.implicitHeight + 8, right.childrenRect.height)

    HoverHandler {
        id: hh
    }

    Ic {
        id: i

        scale: hh.hovered ? 1.12 : 1
        visible: r.icon !== ""
        name: r.icon
        size: 32
        anchors.verticalCenter: parent.verticalCenter

        Behavior on scale {
            NumberAnimation {
                duration: 170 * Th.t
                easing.type: Easing.OutBack
            }

        }

    }

    Column {
        id: t

        x: i.visible ? 44 : 0
        width: r.width - x - right.childrenRect.width - 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Tx {
            width: parent.width
            text: r.title
            font.weight: Font.DemiBold
        }

        Tx {
            width: parent.width
            visible: text !== ""
            text: r.sub
            color: Th.dim
            font.pixelSize: 12
        }

    }

    Row {
        id: right

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
    }

}
