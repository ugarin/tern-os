import QtQuick 2.15

// A piece of coloured plastic with light falling on it from above.
// Leave "tint" transparent for the plain white version.
Rectangle {
    id: g

    property color tint: "transparent"
    property bool pressed: false
    readonly property bool dyed: tint.a > 0
    readonly property color base: pressed ? Qt.darker(tint, 1.25) : tint

    radius: height / 2
    border.width: 1
    border.color: dyed ? Qt.darker(tint, 1.75) : Th.edge
    gradient: Gradient {
        GradientStop { position: 0; color: g.dyed ? Qt.lighter(g.base, 1.25) : g.pressed ? Th.gelLow : Th.gelTop }
        GradientStop { position: 0.49; color: g.dyed ? g.base : g.pressed ? Qt.darker(Th.gelLow, 1.08) : Th.gelMid }
        GradientStop { position: 0.51; color: g.dyed ? Qt.darker(g.base, 1.12) : g.pressed ? Qt.darker(Th.gelLow, 1.15) : Th.gelLow }
        GradientStop { position: 1; color: g.dyed ? Qt.lighter(g.base, 1.55) : g.pressed ? Th.gelLow : Th.gelEnd }
    }

    Rectangle {     // the shine
        x: Math.min(parent.radius, parent.height / 2) * 0.55
        y: 1.5
        width: parent.width - 2 * x
        height: parent.height * 0.44
        radius: Math.min(height / 2, parent.radius)
        opacity: g.pressed ? 0.35 : 1
        gradient: Gradient {
            GradientStop { position: 0; color: g.dyed ? "#c8ffffff" : Th.dark ? "#40ffffff" : "#e6ffffff" }
            GradientStop { position: 1; color: g.dyed ? "#2effffff" : "#10ffffff" }
        }
    }
}
