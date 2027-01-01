import QtQuick 2.15
Rectangle {
    id: r; color: "#0d1230"; property int stage
    gradient: Gradient { GradientStop { position: 0; color: "#1b2250" } GradientStop { position: 1; color: "#080b1e" } }
    Image { id: l; anchors.centerIn: parent; anchors.verticalCenterOffset: -30; source: "file:///usr/share/icons/Tern/places/scalable/tern-logo.svg"; sourceSize: Qt.size(180, 180); opacity: 0; scale: .9; Component.onCompleted: { opacity = 1; scale = 1 } Behavior on opacity { NumberAnimation { duration: 500 } } Behavior on scale { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } } }
    Rectangle { anchors.horizontalCenter: parent.horizontalCenter; anchors.top: l.bottom; anchors.topMargin: 34; width: 190; height: 5; radius: 3; color: "#26ffffff"
        Rectangle { height: parent.height; radius: 3; color: "white"; width: parent.width * Math.min(1, (r.stage + .4) / 6); Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } } } }
}
