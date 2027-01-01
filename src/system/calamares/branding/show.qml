import QtQuick 2.5
import calamares.slideshow 1.0
Presentation {
    id: p
    Timer { interval: 9000; running: p.activatedInCalamares; repeat: true; onTriggered: p.goToNextSlide() }
    Repeater { model: 0 }
    Slide { anchors.fill: parent; Rectangle { anchors.fill: parent; color: "#141a3c" } Image { anchors.fill: parent; source: "file:///usr/share/wallpapers/TernNight/contents/images/2560x1600.jpg"; fillMode: Image.PreserveAspectCrop } Column { anchors.centerIn: parent; spacing: 10; Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Your apps come with you"; color: "white"; font.pixelSize: 34; font.bold: true } Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Double-click an app file to open it."; color: "#e0e6ff"; font.pixelSize: 16 } } }
    Slide { anchors.fill: parent; Image { anchors.fill: parent; source: "file:///usr/share/wallpapers/TernDusk/contents/images/2560x1600.jpg"; fillMode: Image.PreserveAspectCrop } Column { anchors.centerIn: parent; spacing: 10; Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Room for the whole family"; color: "white"; font.pixelSize: 34; font.bold: true } Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Everyone gets a private account. Guests leave nothing behind."; color: "#fff0ea"; font.pixelSize: 16 } } }
    Slide { anchors.fill: parent; Image { anchors.fill: parent; source: "file:///usr/share/wallpapers/TernMidnight/contents/images/2560x1600.jpg"; fillMode: Image.PreserveAspectCrop } Column { anchors.centerIn: parent; spacing: 10; Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Make it yours"; color: "white"; font.pixelSize: 34; font.bold: true } Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Dock or taskbar, light or dark, widgets on the desktop and lock screen."; color: "#dceaff"; font.pixelSize: 16 } } }
}
