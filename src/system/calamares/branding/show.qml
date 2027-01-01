import QtQuick 2.5
import calamares.slideshow 1.0

Presentation {
    id: p

    Timer {
        interval: 9000
        running: p.activatedInCalamares
        repeat: true
        onTriggered: p.goToNextSlide()
    }

    Repeater {
        model: 0
    }

    Slide {
        anchors.fill: parent

        Rectangle {
            anchors.fill: parent
            color: "#1b272d"
        }

        Image {
            anchors.fill: parent
            source: "file:///usr/share/wallpapers/TernNight/contents/images/2560x1600.jpg"
            fillMode: Image.PreserveAspectCrop
        }

        Column {
            // near the top, clear of the sun and the hills
            anchors.horizontalCenter: parent.horizontalCenter
            y: 46
            spacing: 10

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Your apps come with you"
                color: "white"
                font.pixelSize: 34
                font.bold: true
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Double-click an app file to open it."
                color: "#eaf2f5"
                font.pixelSize: 16
            }

        }

    }

    Slide {
        anchors.fill: parent

        Image {
            anchors.fill: parent
            source: "file:///usr/share/wallpapers/TernDusk/contents/images/2560x1600.jpg"
            fillMode: Image.PreserveAspectCrop
        }

        Column {
            // near the top, clear of the sun and the hills
            anchors.horizontalCenter: parent.horizontalCenter
            y: 46
            spacing: 10

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Room for the whole family"
                color: "white"
                font.pixelSize: 34
                font.bold: true
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Everyone gets a private account. Guests leave nothing behind."
                color: "#f8f3f1"
                font.pixelSize: 16
            }

        }

    }

    Slide {
        anchors.fill: parent

        Image {
            anchors.fill: parent
            source: "file:///usr/share/wallpapers/TernMidnight/contents/images/2560x1600.jpg"
            fillMode: Image.PreserveAspectCrop
        }

        Column {
            // near the top, clear of the sun and the hills
            anchors.horizontalCenter: parent.horizontalCenter
            y: 46
            spacing: 10

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Make it yours"
                color: "white"
                font.pixelSize: 34
                font.bold: true
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Dock or taskbar, light or dark, widgets on the desktop and lock screen."
                color: "#e7f1f4"
                font.pixelSize: 16
            }

        }

    }

}
