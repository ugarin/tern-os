import QtQuick 2.15

Rectangle {
    id: s

    property var options: []
    property string value

    signal picked(string v)

    implicitWidth: rw.implicitWidth + 6
    implicitHeight: 36
    radius: 8
    color: Th.soft
    onValueChanged: thumb.place()
    Component.onCompleted: thumb.place()

    Rectangle {
        id: thumb

        function place() {
            for (var i = 0; i < rp.count; i++) {
                var c = rp.itemAt(i);
                if (c && c.on) {
                    x = c.x + 3;
                    width = c.width;
                    visible = true;
                    return ;
                }
            }
            visible = false;
        }

        y: 3
        height: 30
        radius: 6
        color: Th.dark ? "#505b5e" : "white"
        border.width: 1
        border.color: Th.line

        Behavior on x {
            NumberAnimation {
                duration: 210 * Th.t
                easing.type: Easing.OutCubic
            }

        }

        Behavior on width {
            NumberAnimation {
                duration: 210 * Th.t
                easing.type: Easing.OutCubic
            }

        }

    }

    Row {
        id: rw

        onWidthChanged: thumb.place()
        x: 3
        y: 3

        Repeater {
            id: rp

            model: s.options

            Rectangle {
                readonly property bool on: modelData[0] === s.value

                width: tt.implicitWidth + 26
                height: 30
                radius: 6
                color: !on && ma.containsMouse ? Th.soft : "transparent"
                onOnChanged: thumb.place()

                Tx {
                    id: tt

                    anchors.centerIn: parent
                    text: modelData[1]
                    wrapMode: Text.NoWrap
                    font.pixelSize: 13
                    font.weight: parent.on ? Font.DemiBold : Font.Medium
                }

                MouseArea {
                    id: ma

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: s.picked(modelData[0])
                }

                Behavior on color {
                    ColorAnimation {
                        duration: 120
                    }

                }

            }

        }

    }

}
