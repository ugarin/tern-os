import QtQuick 2.15
Rectangle { id: s; property var options: []; property string value; signal picked(string v); implicitWidth: rw.implicitWidth + 6; implicitHeight: 36; radius: 11; color: Th.soft
    Rectangle { id: thumb; y: 3; height: 30; radius: 9; color: Th.dark ? "#4a5064" : "white"; border.width: 1; border.color: Th.line; Behavior on x { NumberAnimation { duration: 210*Th.t; easing.type: Easing.OutCubic } } Behavior on width { NumberAnimation { duration: 210*Th.t; easing.type: Easing.OutCubic } }
        function place() { for (var i = 0; i < rp.count; i++) { var c = rp.itemAt(i); if (c && c.on) { x = c.x + 3; width = c.width; visible = true; return } } visible = false } }
    onValueChanged: thumb.place(); Component.onCompleted: thumb.place()
    Row { id: rw; onWidthChanged: thumb.place(); x: 3; y: 3
        Repeater { id: rp; model: s.options; Rectangle { readonly property bool on: modelData[0] === s.value; width: tt.implicitWidth + 26; height: 30; radius: 9; color: !on && ma.containsMouse ? Th.soft : "transparent"; onOnChanged: thumb.place(); Behavior on color { ColorAnimation { duration: 120 } }
            Tx { id: tt; anchors.centerIn: parent; text: modelData[1]; wrapMode: Text.NoWrap; font.pixelSize: 13; font.weight: parent.on ? Font.DemiBold : Font.Medium }
            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: s.picked(modelData[0]) } } } } }
