import QtQuick 2.15

Rectangle {
    id: t

    property bool ok: true

    function show(m, good) {
        tx.text = m;
        ok = good !== false;
        opacity = 1;
        y = parent.height - height - 26;
        tm.restart();
    }

    anchors.horizontalCenter: parent.horizontalCenter
    y: parent.height
    width: Math.min(parent.width - 60, tx.implicitWidth + 60)
    height: tx.height + 24
    radius: 10
    color: Th.dark ? "#3f484b" : "#2a3335"
    opacity: 0
    z: 100
    visible: opacity > 0

    Rectangle {
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        width: 10
        height: 10
        radius: 5
        color: t.ok ? "#59a984" : "#e08474"
    }

    Tx {
        id: tx

        x: 38
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, t.parent.width - 130)
        color: "white"
        font.pixelSize: 13
        font.weight: Font.Medium
    }

    Timer {
        id: tm

        interval: 4200
        onTriggered: {
            t.opacity = 0;
            t.y = t.parent.height;
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: 200
        }

    }

    Behavior on y {
        NumberAnimation {
            duration: 260
            easing.type: Easing.OutCubic
        }

    }

}
