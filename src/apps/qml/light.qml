import QtQuick 2.15
import QtQuick.Window 2.15

Window {
    id: w

    property real warm: 0

    visible: true
    visibility: Window.FullScreen
    color: Qt.rgba(1, 1 - warm * 0.22, 1 - warm * 0.55, 1)
    title: "Screen Light"

    MouseArea {
        anchors.fill: parent
        onClicked: Qt.quit()
        onWheel: w.warm = Math.max(0, Math.min(1, w.warm + (wheel.angleDelta.y > 0 ? 0.1 : -0.1)))
    }

    Item {
        focus: true
        Keys.onPressed: Qt.quit()
    }

    Text {
        id: h

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 50
        text: "Scroll for a warmer light. Click to close."
        color: "#8e9698"
        font.pixelSize: 15

        SequentialAnimation on opacity {
            PauseAnimation {
                duration: 2500
            }

            NumberAnimation {
                to: 0
                duration: 800
            }

        }

    }

}
