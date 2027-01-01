import QtQuick 2.15

Item {
    id: b

    property string text
    property string icon
    property bool primary: false
    property bool danger: false
    property bool busy: false
    readonly property bool dyed: primary || danger

    signal clicked()

    implicitWidth: Math.max(r.implicitWidth + 32, 76)
    implicitHeight: 30
    opacity: enabled ? 1 : 0.5
    activeFocusOnTab: true
    Keys.onReturnPressed: if (!busy) clicked()
    Keys.onSpacePressed: if (!busy) clicked()

    Rectangle {     // soft drop shadow
        anchors.fill: parent
        anchors.topMargin: 2
        anchors.bottomMargin: -1
        radius: height / 2
        color: "#26000000"
    }
    Rectangle {     // focus glow
        anchors.fill: parent
        anchors.margins: -3
        radius: height / 2
        visible: b.activeFocus
        color: "transparent"
        border.width: 3
        border.color: Qt.rgba(Th.accent.r, Th.accent.g, Th.accent.b, 0.45)
    }
    Gel {
        anchors.fill: parent
        tint: b.primary ? (m.containsMouse ? Qt.lighter(Th.accent, 1.08) : Th.accent) : b.danger ? Th.bad : "transparent"
        pressed: m.pressed
    }

    Row {
        id: r

        anchors.centerIn: parent
        spacing: 7

        Ic {
            visible: b.icon !== "" && !b.busy
            name: b.icon
            size: 16
            anchors.verticalCenter: parent.verticalCenter
        }
        Spin {
            visible: b.busy
            size: 14
            color: b.dyed ? "white" : Th.ink
            anchors.verticalCenter: parent.verticalCenter
        }
        Tx {
            visible: text !== ""
            text: b.text
            wrapMode: Text.NoWrap
            font.pixelSize: 12
            font.weight: b.dyed ? Font.Bold : Font.Normal
            color: b.dyed ? "white" : Th.ink
            style: b.dyed ? Text.Raised : Text.Normal
            styleColor: "#73000000"
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: m

        anchors.fill: parent
        hoverEnabled: true
        onClicked: if (!b.busy) b.clicked()
    }
}
