import QtQuick 2.15
import Tern 1.0

Page {
    id: p
    property var w
    property var s: null

    title: "Display"
    onVisibleChanged: if (visible) be.display()
    Connections {
        target: be
        function onDone(tag, r) {
            if (tag === "display" && r.screens) p.s = r
            if (tag === "display-change") {
                toast.show(r.msg, r.ok)
                be.display()
            }
        }
    }
    function night(change) {
        var n = Object.assign({}, s.night, change)
        s = Object.assign({}, s, {night: n})
        be.setNight(n.on, n.warm, n.auto)
    }

    Card {
        Tx { text: "Brightness"; font.weight: Font.Bold }
        Level {
            icon: "tern-display"
            from: p.s && p.s.light.how === "picture" ? 20 : 1
            value: p.s ? p.s.light.level : 100
            onChanged: if (p.s) be.setBrightness(v, p.s.light.how)
        }
        Tx {
            visible: !!p.s && p.s.light.how !== "panel"
            width: parent.width
            color: Th.dim
            font.pixelSize: 12
            text: p.s && p.s.light.how === "monitor" ? "This changes the monitor itself, so it can take a second to react." : "This monitor can't be dimmed by the PC, so the picture gets darker instead. To save power, use the buttons on the monitor."
        }
    }
    Card {
        Rw { title: "Night light"; sub: "Warmer colours that are easier on your eyes in the evening"; Sw { on: !!p.s && p.s.night.on; onToggled: p.night({on: v}) } }
        Rw {
            visible: !!p.s && p.s.night.on
            title: "When"
            Seg { options: [["always", "Always"], ["evening", "20:00 to 07:00"]]; value: p.s && p.s.night.auto ? "evening" : "always"; onPicked: p.night({auto: v === "evening"}) }
        }
        Level {
            visible: !!p.s && p.s.night.on
            title: "Warmth"
            value: p.s ? (6000 - p.s.night.warm) / 40 : 0
            onChanged: p.night({warm: Math.round(6000 - v * 40)})
        }
    }
    Repeater {
        model: p.s ? p.s.screens : []
        Card {
            id: scr
            readonly property var o: modelData
            readonly property var now: o.modes.find(function (m) { return m.id === o.mode }) || o.modes[0]
            readonly property var sizes: o.modes.map(function (m) { return m.size }).filter(function (v, i, a) { return a.indexOf(v) === i })

            Row {
                width: parent.width
                Tx { width: parent.width - 60; text: (scr.o.laptop ? "Built-in screen" : "Monitor") + " (" + scr.o.name + ")"; font.weight: Font.Bold }
                Sw { visible: p.s.screens.length > 1; on: scr.o.on; onToggled: be.setScreen(scr.o.name, "on", v ? "enable" : "disable") }
            }
            Rw {
                visible: scr.o.on && !!scr.now
                title: "Resolution"
                sub: scr.now && scr.sizes[0] === scr.now.size ? "Sharpest for this screen" : ""
                Pick {
                    options: scr.sizes.map(function (v) { return [v, v] })
                    value: scr.now ? scr.now.size : ""
                    onPicked: be.setScreen(scr.o.name, "mode", scr.o.modes.find(function (m) { return m.size === v }).id)
                }
            }
            Rw {
                visible: scr.o.on && !!scr.now
                title: "Refresh rate"
                sub: "Higher looks smoother and uses a bit more power"
                Pick {
                    width: 130
                    options: scr.o.modes.filter(function (m) { return scr.now && m.size === scr.now.size }).map(function (m) { return [m.id, m.rate + " Hz"] })
                    value: scr.o.mode
                    onPicked: be.setScreen(scr.o.name, "mode", v)
                }
            }
            Rw {
                visible: scr.o.on
                title: "Rotation"
                Seg { options: [["1", "Normal"], ["2", "Left"], ["8", "Right"], ["4", "Upside down"]]; value: String(scr.o.turn); onPicked: be.setScreen(scr.o.name, "turn", v) }
            }
            Rw {
                visible: p.s.screens.length > 1 && scr.o.on
                title: "Main screen"
                sub: "Gets the bar, the dock and new windows"
                Sw { on: scr.o.primary; enabled: !on; onToggled: be.setScreen(scr.o.name, "primary", "") }
            }
        }
    }
    Card {
        Rw {
            title: "Size of text and buttons"
            sub: "Takes effect after you sign out and back in"
            Seg { options: [["1", "100%"], ["1.25", "125%"], ["1.5", "150%"], ["1.75", "175%"], ["2", "200%"]]; value: p.s ? String(p.s.scale) : "1"; onPicked: be.setScale(parseFloat(v)) }
        }
        Rw { title: "Arrange screens"; sub: "Drag monitors into the order they stand on your desk"; Btn { text: "Open"; onClicked: be.kcm("kcm_kscreen") } }
    }
}
