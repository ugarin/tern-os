import QtQuick 2.15
import QtQuick.Controls 2.15

// A scroll bar you can see and grab
ScrollBar {
    id: s

    policy: size < 1 ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
    implicitWidth: 16
    padding: 1
    minimumSize: 0.08

    background: Rectangle {
        border.width: 1
        border.color: Th.dark ? "#1b1d1f" : "#b3bac0"
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Th.dark ? "#1d1f21" : "#d2d7db" }
            GradientStop { position: 1; color: Th.dark ? "#34383b" : "#fafbfc" }
        }
    }
    contentItem: Item {
        implicitWidth: 14

        Rectangle {
            anchors.fill: parent
            radius: 7
            border.width: 1
            border.color: Qt.darker(Th.accent, 1.7)
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.lighter(Th.accent, 1.35) }
                GradientStop { position: 0.45; color: s.pressed ? Qt.darker(Th.accent, 1.2) : Th.accent }
                GradientStop { position: 1; color: Qt.lighter(Th.accent, 1.6) }
            }

            Rectangle {
                x: 2
                y: 5
                width: 4
                height: parent.height - 10
                radius: 2
                color: "#8cffffff"
            }
        }
    }
}
