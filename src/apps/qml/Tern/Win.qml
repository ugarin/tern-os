import QtQuick 2.15
import QtQuick.Window 2.15

Window {
    id: w

    visible: true
    color: Th.bg

    Stripes {
        anchors.fill: parent
        z: -1
    }

    Binding {
        target: Th
        property: "dark"
        value: be.dark
    }

    Binding {
        target: Th
        property: "accent"
        value: be.accent
    }

    Binding {
        target: Th
        property: "motion"
        value: be.motion
    }

    Behavior on color {
        ColorAnimation {
            duration: 260
        }

    }

}
