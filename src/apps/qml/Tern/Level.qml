import QtQuick 2.15

// A row with a slider and its value: volume, brightness, speed.
// "changed" fires while dragging, at most every 80 ms, and once at the end.
Item {
    id: l
    property string title
    property string icon
    property real value: 0
    property real from: 0
    property real to: 100
    property real step: 1
    property string unit: "%"
    property bool muted: false
    property bool canMute: false
    signal changed(real v)
    signal mute(bool on)

    width: parent ? parent.width : 400
    implicitHeight: title ? 58 : 36
    onValueChanged: if (!s.pressed) s.value = value

    Tx {
        visible: l.title !== ""
        text: l.title
        font.weight: Font.Medium
        width: parent.width - 70
        elide: Text.ElideRight
        wrapMode: Text.NoWrap
    }
    Tx {
        anchors.right: parent.right
        y: l.title ? 0 : 8
        text: l.muted ? "Muted" : Math.round(s.value) + l.unit
        color: Th.dim
        font.pixelSize: 13
    }
    Ic {
        id: ic
        visible: l.icon !== ""
        name: l.icon
        size: 22
        y: l.title ? 28 : 6
        opacity: l.muted ? .4 : 1
        MouseArea {
            anchors.fill: parent
            enabled: l.canMute
            cursorShape: l.canMute ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: l.mute(!l.muted)
        }
    }
    Sld {
        id: s
        x: ic.visible ? 32 : 0
        y: l.title ? 25 : 3
        width: parent.width - x - (l.title ? 0 : 60)
        from: l.from
        to: l.to
        stepSize: l.step
        opacity: l.muted ? .5 : 1
        onMoved: if (!wait.running) wait.start()
        onPressedChanged: if (!pressed) { wait.stop(); l.changed(value) }
    }
    Timer {
        id: wait
        interval: 80
        onTriggered: l.changed(s.value)
    }
}
