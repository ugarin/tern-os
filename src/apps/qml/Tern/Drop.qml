import QtQuick 2.15
import QtQuick.Dialogs 1.3

Rectangle {
    id: d

    property string label: "Drop a file here"
    property string sub: "or click to choose one"
    property var filters: ["All files (*)"]
    property bool multiple: false
    property string icon: "tern-run"

    signal files(var list)

    radius: 12
    implicitHeight: 170
    color: da.containsDrag ? Qt.rgba(Th.accent.r, Th.accent.g, Th.accent.b, 0.16) : m.containsMouse ? Th.hover : Th.soft
    border.width: 2
    border.color: da.containsDrag ? Th.accent : Th.line
    scale: da.containsDrag ? 1.02 : 1

    Column {
        anchors.centerIn: parent
        spacing: 6
        width: parent.width - 30

        Ic {
            name: d.icon
            size: 56
            anchors.horizontalCenter: parent.horizontalCenter
        }

        Tx {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: d.label
            font.pixelSize: 16
            font.weight: Font.DemiBold
        }

        Tx {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: d.sub
            color: Th.dim
            font.pixelSize: 12
        }

    }

    MouseArea {
        id: m

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: fd.open()
    }

    DropArea {
        id: da

        anchors.fill: parent
        onDropped: {
            if (drop.hasUrls) {
                var o = [];
                for (var i = 0; i < drop.urls.length; i++) o.push(be.local(String(drop.urls[i])))
                d.files(o);
            }
        }
    }

    FileDialog {
        id: fd

        title: d.label
        selectMultiple: d.multiple
        nameFilters: d.filters
        onAccepted: {
            var o = [];
            for (var i = 0; i < fileUrls.length; i++) o.push(be.local(String(fileUrls[i])))
            d.files(o);
        }
    }

    Behavior on color {
        ColorAnimation {
            duration: 140
        }

    }

    Behavior on scale {
        NumberAnimation {
            duration: 180 * Th.t
            easing.type: Easing.OutBack
        }

    }

}
