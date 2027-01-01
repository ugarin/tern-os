import QtQuick 2.15
import Tern 1.0

Page {
    id: p
    property var w
    property var s: null

    title: "Accessibility"
    onVisibleChanged: if (visible) be.access()
    Connections {
        target: be
        function onDone(tag, r) {
            if (tag === "access" && r.cursor) p.s = r
            if (tag === "access-change") again.restart()
        }
    }
    Timer { id: again; interval: 1500; onTriggered: be.access() }
    component Toggle: Rw {
        property string key
        Sw { on: !!p.s && p.s[key]; onToggled: { var n = Object.assign({}, p.s); n[key] = v; p.s = n; be.setAccess(key, v) } }
    }

    Card {
        Tx { text: "Seeing"; font.weight: Font.Bold }
        Toggle { key: "reader"; title: "Screen reader"; sub: "Reads out what is on the screen" }
        Rw { title: "Magnifier"; sub: "Hold Windows and press + to zoom in, - to zoom out"; Btn { text: "Open the lens"; onClicked: be.launch("kmag") } }
        Rw { title: "Pointer size"; Seg { options: [["24", "Normal"], ["36", "Large"], ["48", "Huge"]]; value: p.s ? String(p.s.cursor) : "24"; onPicked: be.setCursor(parseInt(v)) } }
        Rw { title: "Bigger text and buttons"; Btn { text: "Open Display"; onClicked: w.page = "display" } }
        Toggle { key: "calm"; title: "Less movement"; sub: "Turns animations off" }
    }
    Card {
        Tx { text: "Hearing"; font.weight: Font.Bold }
        Toggle { key: "flash"; title: "Flash the screen for alerts" }
    }
    Card {
        Tx { text: "Typing and pointing"; font.weight: Font.Bold }
        Toggle { key: "keys"; title: "On-screen keyboard"; sub: "Type with a mouse, a finger or a pen" }
        Toggle { key: "sticky"; title: "Sticky keys"; sub: "Press Ctrl, Alt or Shift first, then the other key" }
        Toggle { key: "slow"; title: "Slow keys"; sub: "Ignores keys that are only brushed" }
        Rw { title: "More options"; Btn { text: "Open"; onClicked: be.kcm("kcm_access") } }
    }
}
