import QtQuick 2.15
import QtQuick.Controls 2.15

Tile {
    id: t

    property string note: ""

    signal edited(string text)

    stained: true
    c1: "#f2d7a8"
    c2: "#ecc37d"
    ink: "#3e2c0e"

    Text {
        id: h

        text: "Notes"
        color: "#996917"
        font.pixelSize: 13 * t.u
        font.weight: Font.Bold
    }

    ScrollView {
        anchors.fill: parent
        anchors.topMargin: h.height + 3 * t.u
        clip: true

        TextArea {
            text: t.note
            placeholderText: "Write something…"
            placeholderTextColor: "#83632d"
            color: t.ink
            font.pixelSize: 13 * t.u
            wrapMode: TextEdit.Wrap
            background: null
            padding: 0
            selectByMouse: true
            selectionColor: "#bc811c"
            onEditingFinished: t.edited(text)
            onTextChanged: sv.restart()

            Timer {
                id: sv

                interval: 800
                onTriggered: t.edited(parent.text)
            }

        }

    }

}
