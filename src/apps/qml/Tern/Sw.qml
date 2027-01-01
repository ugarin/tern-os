import QtQuick 2.15
Rectangle { id: s; property bool on: false; signal toggled(bool v); implicitWidth: 46; implicitHeight: 28; radius: 14; color: on ? "#2fc46a" : (Th.dark ? "#454a5a" : "#cfd4e0"); activeFocusOnTab: true; opacity: enabled ? 1 : .5
    border.width: activeFocus ? 2 : 0; border.color: Th.accent
    Behavior on color { ColorAnimation { duration: 160 } }
    Rectangle { width: 24; height: 24; radius: 12; y: 2; x: s.on ? 20 : 2; color: "white"; Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } } Rectangle { anchors.fill: parent; anchors.margins: -1; z: -1; radius: 13; color: "#22000000" } }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: s.toggled(!s.on) }
    Keys.onSpacePressed: toggled(!on) }
