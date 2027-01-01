import QtQuick 2.15
import Tern 1.0

Page {
    id: p
    property var w
    property var s: null

    title: "Mouse and keyboard"
    onVisibleChanged: if (visible) be.inputs()
    Connections {
        target: be
        function onDone(tag, r) {
            if (tag === "inputs" && r.keys) p.s = r
            if (tag === "inputs-change") {
                toast.show(r.msg, r.ok)
                be.inputs()
            }
        }
    }
    function set(group, key, value) {
        var next = Object.assign({}, s), part = Object.assign({}, s[group])
        part[key] = value
        next[group] = part
        s = next
        be.setInput(group, key, value)
    }
    function name(id) {
        var k = s.keys.all.find(function (l) { return l.id === id })
        return k ? k.name : id
    }

    Card {
        Tx { text: "Mouse"; font.weight: Font.Bold }
        Level { title: "Pointer speed"; value: p.s ? (p.s.mouse.speed + 1) * 50 : 50; onChanged: p.set("mouse", "speed", Math.round(v * 2 - 100) / 100) }
        Rw { title: "Speed up with fast movement"; sub: "Turn this off for shooters and drawing"; Sw { on: !!p.s && !p.s.mouse.flat; onToggled: p.set("mouse", "flat", !v) } }
        Rw { title: "Reverse the scroll wheel"; Sw { on: !!p.s && p.s.mouse.natural; onToggled: p.set("mouse", "natural", v) } }
        Rw { title: "Left-handed"; sub: "Swaps the two buttons"; Sw { on: !!p.s && p.s.mouse.left; onToggled: p.set("mouse", "left", v) } }
    }
    Card {
        visible: !!p.s && p.s.hasPad
        Tx { text: "Touchpad"; font.weight: Font.Bold }
        Level { title: "Pointer speed"; value: p.s ? (p.s.pad.speed + 1) * 50 : 50; onChanged: p.set("pad", "speed", Math.round(v * 2 - 100) / 100) }
        Rw { title: "Tap to click"; sub: "Two fingers for a right click"; Sw { on: !!p.s && p.s.pad.tap; onToggled: p.set("pad", "tap", v) } }
        Rw { title: "Content follows your fingers"; Sw { on: !!p.s && p.s.pad.natural; onToggled: p.set("pad", "natural", v) } }
        Rw { title: "Ignore the touchpad while typing"; Sw { on: !!p.s && p.s.pad.typing; onToggled: p.set("pad", "typing", v) } }
    }
    Card {
        Tx { text: "Keyboards"; font.weight: Font.Bold }
        Repeater {
            model: p.s ? p.s.keys.on : []
            Rw {
                title: p.name(modelData)
                sub: index === 0 ? "Used at sign-in" : ""
                Btn { visible: index > 0; text: "Make first"; onClicked: be.setLayouts([modelData].concat(p.s.keys.on.filter(function (k) { return k !== modelData }))) }
                Btn { visible: p.s.keys.on.length > 1; text: "Remove"; onClicked: be.setLayouts(p.s.keys.on.filter(function (k) { return k !== modelData })) }
            }
        }
        Rw {
            visible: !!p.s && p.s.keys.on.length < 4
            title: "Add a keyboard"
            sub: "Switch with Windows + Space"
            Pick {
                options: p.s ? p.s.keys.all.filter(function (l) { return p.s.keys.on.indexOf(l.id) < 0 }).map(function (l) { return [l.id, l.name] }) : []
                displayText: "Choose"
                onPicked: be.setLayouts(p.s.keys.on.concat([v]))
            }
        }
    }
    Card {
        Tx { text: "Typing"; font.weight: Font.Bold }
        Level { id: dl; title: "Wait before a held key repeats"; from: 150; to: 1000; step: 10; unit: " ms"; value: p.s ? p.s.keys.delay : 500; onChanged: { value = v; be.setTyping(v, rt.value, nl.on) } }
        Level { id: rt; title: "Repeat speed"; from: 5; to: 60; unit: " per second"; value: p.s ? p.s.keys.rate : 25; onChanged: { value = v; be.setTyping(dl.value, v, nl.on) } }
        Rw { title: "Num Lock on at sign-in"; Sw { id: nl; on: !!p.s && p.s.keys.numlock; onToggled: { on = v; be.setTyping(dl.value, rt.value, v) } } }
        Rw { title: "Keyboard shortcuts"; Btn { text: "Open"; onClicked: be.kcm("kcm_keys") } }
        Rw { title: "Game controllers"; sub: "Test buttons and sticks"; Btn { text: "Open"; onClicked: be.kcm("kcm_joystick") } }
    }
}
