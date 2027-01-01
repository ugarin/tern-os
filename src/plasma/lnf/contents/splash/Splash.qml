import QtQuick 2.15

Rectangle {
    id: r

    property int stage

    color: "#131e24"

    Image {
        id: l

        anchors.centerIn: parent
        anchors.verticalCenterOffset: -30
        source: "file:///usr/share/icons/Tern/places/scalable/tern-logo-light.svg"
        sourceSize: Qt.size(180, 180)
        opacity: 0
        scale: 0.9
        Component.onCompleted: {
            opacity = 1;
            scale = 1;
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 500
            }

        }

        Behavior on scale {
            NumberAnimation {
                duration: 700
                easing.type: Easing.OutCubic
            }

        }

    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: l.bottom
        anchors.topMargin: 34
        width: 190
        height: 5
        radius: 3
        color: "#26ffffff"

        Rectangle {
            height: parent.height
            radius: 3
            color: "white"
            width: parent.width * Math.min(1, (r.stage + 0.4) / 6)

            Behavior on width {
                NumberAnimation {
                    duration: 500
                    easing.type: Easing.OutCubic
                }

            }

        }

    }

    gradient: Gradient {
        GradientStop {
            position: 0
            color: "#1a2f39"
        }

        GradientStop {
            position: 1
            color: "#0d171c"
        }

    }

}
