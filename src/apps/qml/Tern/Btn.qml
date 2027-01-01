import QtQuick 2.15

Rectangle {
    id: b

    property string text
    property string icon
    property bool primary: false
    property bool danger: false
    property bool busy: false

    signal clicked()

    implicitWidth: r.implicitWidth + 30
    implicitHeight: 36
    radius: 8
    opacity: enabled ? 1 : 0.45
    activeFocusOnTab: true
    color: primary ? (m.pressed ? Qt.darker(Th.accent, 1.18) : m.containsMouse ? Qt.lighter(Th.accent, 1.08) : Th.accent) : danger ? (m.containsMouse ? Th.bad : Qt.rgba(0.91, 0.21, 0.25, 0.13)) : m.pressed ? Th.hover : m.containsMouse ? Th.hover : Th.soft
    border.width: activeFocus ? 2 : 0
    border.color: Qt.lighter(Th.accent, 1.3)
    scale: m.pressed ? 0.95 : 1
    Keys.onReturnPressed: {
        if (!busy) {
            clicked();
        }
    }
    Keys.onSpacePressed: {
        if (!busy) {
            clicked();
        }
    }

    Row {
        id: r

        anchors.centerIn: parent
        spacing: 8

        Ic {
            visible: b.icon !== "" && !b.busy
            name: b.icon
            size: 18
            anchors.verticalCenter: parent.verticalCenter
        }

        Spin {
            visible: b.busy
            size: 16
            color: b.primary ? "white" : Th.accent
            anchors.verticalCenter: parent.verticalCenter
        }

        Tx {
            visible: text !== ""
            text: b.text
            wrapMode: Text.NoWrap
            font.pixelSize: 13
            font.weight: Font.DemiBold
            color: b.primary || (b.danger && m.containsMouse) ? "white" : b.danger ? Th.bad : Th.ink
            anchors.verticalCenter: parent.verticalCenter
        }

    }

    MouseArea {
        id: m

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (!b.busy) {
                b.clicked();
            }
        }
    }

    Behavior on color {
        ColorAnimation {
            duration: 110
        }

    }

    Behavior on scale {
        NumberAnimation {
            duration: 130 * Th.t
            easing.type: Easing.OutBack
        }

    }

}
