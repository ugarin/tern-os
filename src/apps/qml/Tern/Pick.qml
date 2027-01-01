import QtQuick 2.15
import QtQuick.Controls 2.15

// A drop-down. model: [[value, label], …]
ComboBox {
    id: c
    property var options: []
    property var value
    signal picked(var v)

    implicitWidth: 220
    implicitHeight: 28
    model: options.map(function (o) { return o[1] })
    currentIndex: options.findIndex(function (o) { return o[0] === c.value })
    onActivated: picked(options[index][0])

    contentItem: Tx {
        leftPadding: 12
        rightPadding: 28
        text: c.displayText
        font.pixelSize: 13
        elide: Text.ElideRight
        wrapMode: Text.NoWrap
        verticalAlignment: Text.AlignVCenter
    }
    indicator: Canvas {
        x: c.width - width - 12
        y: (c.height - height) / 2
        width: 10
        height: 6
        onPaint: {
            var g = getContext("2d")
            g.reset()
            g.strokeStyle = Th.dim
            g.lineWidth = 1.6
            g.moveTo(1, 1)
            g.lineTo(5, 5)
            g.lineTo(9, 1)
            g.stroke()
        }
    }
    background: Gel {
        radius: 6
        pressed: c.pressed
    }
    delegate: ItemDelegate {
        width: c.width
        height: 26
        highlighted: c.highlightedIndex === index
        contentItem: Tx {
            text: modelData
            color: highlighted ? "white" : Th.ink
            font.pixelSize: 13
            font.weight: c.currentIndex === index ? Font.DemiBold : Font.Normal
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 0
            color: highlighted ? Th.accent : "transparent"
        }
    }
    popup: Popup {
        y: c.height + 4
        width: c.width
        height: Math.min(contentItem.implicitHeight + 12, 320)
        padding: 6
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: c.popup.visible ? c.delegateModel : null
            currentIndex: c.highlightedIndex
            ScrollBar.vertical: Scroll {}
        }
        background: Rectangle {
            radius: 4
            color: Th.card
            border.width: 1
            border.color: Th.edge
        }
    }
}
