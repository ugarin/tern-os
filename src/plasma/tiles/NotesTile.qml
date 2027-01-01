import QtQuick 2.15
import QtQuick.Controls 2.15
Tile {
    id: t
    property string note: ""
    signal edited(string text)
    c1: "#fff3b0"; c2: "#ffe27d"; ink: "#4a3b06"
    Text { id: h; text: "Notes"; color: "#b98a00"; font.pixelSize: 13*t.u; font.weight: Font.Bold }
    ScrollView { anchors.fill: parent; anchors.topMargin: h.height + 3*t.u; clip: true
        TextArea { text: t.note; placeholderText: "Write something…"; placeholderTextColor: "#9a7d1f"; color: t.ink; font.pixelSize: 13*t.u; wrapMode: TextEdit.Wrap; background: null; padding: 0; selectByMouse: true; selectionColor: "#e3b000"; onEditingFinished: t.edited(text); onTextChanged: sv.restart(); Timer { id: sv; interval: 800; onTriggered: t.edited(parent.text) } } }
}
