import QtQuick 2.15

// A row of joined buttons, one of them pushed in
Item {
    id: s

    property var options: []
    property string value

    signal picked(string v)

    implicitWidth: rw.implicitWidth
    implicitHeight: 28

    Gel {
        anchors.fill: parent
        radius: 6
    }
    Row {
        id: rw

        Repeater {
            model: s.options

            Item {
                readonly property bool on: modelData[0] === s.value

                width: tt.implicitWidth + 24
                height: s.height

                Gel {
                    visible: parent.on || ma.pressed
                    anchors.fill: parent
                    radius: 6
                    tint: Th.accent
                }
                Rectangle {
                    visible: index > 0
                    y: 4
                    width: 1
                    height: parent.height - 8
                    color: Th.line
                }
                Tx {
                    id: tt

                    anchors.centerIn: parent
                    text: modelData[1]
                    wrapMode: Text.NoWrap
                    font.pixelSize: 12
                    color: parent.on || ma.pressed ? "white" : Th.ink
                    style: parent.on ? Text.Raised : Text.Normal
                    styleColor: "#66000000"
                }
                MouseArea {
                    id: ma

                    anchors.fill: parent
                    onClicked: s.picked(modelData[0])
                }
            }
        }
    }
}
