import QtQuick 2.15
import QtQuick.Controls 2.15
import Tern 1.0

Win {
    id: w

    property var list: be.all()
    property bool on: false
    property int s: 0
    property var lv: []

    title: "Voice Memos"
    width: 640
    height: 680
    minimumWidth: 520
    minimumHeight: 480
    onClosing: be.stop()

    Timer {
        interval: 1000
        repeat: true
        running: w.on
        onTriggered: w.s++
    }

    Connections {
        function onLevel(v) {
            var a = w.lv.concat([v]);
            w.lv = a.slice(-60);
        }

        function onDone(t, r) {
            if (t === "mic") {
                w.on = false;
                toast.show(r.msg, false);
            }
        }

        target: be
    }

    ListView {
        anchors.fill: parent
        anchors.margins: 22
        anchors.bottomMargin: 210
        clip: true
        spacing: 8
        model: w.list

        header: Tx {
            text: "Voice Memos"
            font.pixelSize: 27
            font.weight: Font.Bold
            bottomPadding: 14
        }

        delegate: Rectangle {
            width: parent ? parent.width : 0
            height: 66
            radius: 6
            color: Th.card
            border.width: 1
            border.color: Th.line

            TextInput {
                x: 16
                y: 13
                width: 300
                clip: true
                text: modelData.name
                color: Th.ink
                font.family: "DejaVu Sans Condensed"
                font.pixelSize: 15
                font.weight: Font.DemiBold
                selectByMouse: true
                onEditingFinished: {
                    if (text !== modelData.name) {
                        be.ren(modelData.path, text);
                        w.list = be.all();
                    }
                }
            }

            Tx {
                x: 16
                y: 37
                text: modelData.when + "  ·  " + Math.floor(modelData.len / 60) + ":" + ("0" + modelData.len % 60).slice(-2)
                color: Th.dim
                font.pixelSize: 12
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Btn {
                    text: "Play"
                    onClicked: be.open(modelData.path)
                }

                Btn {
                    danger: true
                    text: "Delete"
                    onClicked: {
                        be.rm(modelData.path);
                        w.list = be.all();
                    }
                }

            }

        }

    }

    Tx {
        visible: !w.list.length
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -80
        text: "Press the red button to record."
        color: Th.dim
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 196
        color: Th.side

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 16
            height: 54
            spacing: 4

            Repeater {
                model: 60

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 4
                    radius: 2
                    height: 4 + 50 * Math.min(1, w.lv[index] || 0)
                    color: "#db705d"
                    opacity: w.on ? 1 : 0.3
                }

            }

        }

        Tx {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 76
            text: Math.floor(w.s / 60) + ":" + ("0" + w.s % 60).slice(-2)
            font.pixelSize: 17
            font.weight: Font.DemiBold
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 108
            width: 70
            height: 70
            radius: 35
            color: "transparent"
            border.width: 4
            border.color: Th.dim

            Rectangle {
                anchors.centerIn: parent
                width: w.on ? 28 : 56
                height: width
                radius: w.on ? 7 : 28
                color: "#db705d"

                Behavior on width {
                    NumberAnimation {
                        duration: 140
                    }

                }

            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (w.on) {
                        be.stop();
                        w.on = false;
                        w.list = be.all();
                    } else {
                        w.s = 0;
                        w.lv = [];
                        w.on = be.rec();
                    }
                }
            }

        }

    }

    Toast {
        id: toast
    }

}
