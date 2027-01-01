import QtQuick 2.15
import Tern 1.0

Page {
    id: p
    property var w
    property var s: be.saver()
    function set(key, value) {
        var n = Object.assign({}, s)
        n[key] = value
        s = n
        be.setSaver(n.on, n.name, n.minutes)
    }

    title: "Screen saver"

    Card {
        Rw { icon: "tern-saver"; title: "Use a screen saver"; sub: "Films and games are never interrupted"; Sw { on: p.s.on; onToggled: p.set("on", v) } }
        Rw { title: "Start after"; Pick { width: 150; options: [[1, "1 minute"], [2, "2 minutes"], [5, "5 minutes"], [10, "10 minutes"], [20, "20 minutes"], [30, "30 minutes"]]; value: p.s.minutes; onPicked: p.set("minutes", v) } }
        Rw { title: "Ask for the password afterwards"; Btn { text: "Settings..."; onClicked: be.kcm("kcm_screenlocker") } }
    }
    Card {
        Row {
            width: parent.width
            Tx { width: parent.width - 90; text: "Choose one"; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
            Btn { text: "Preview"; onClicked: be.launch("tern-saver --now " + p.s.name) }
        }
        Flow {
            width: parent.width
            Repeater {
                model: p.s.all
                Choice { width: parent.width / 2; label: modelData.title; sub: modelData.gl ? "3D" : "Runs on any PC"; height: 42; on: p.s.name === modelData.id; onPicked: p.set("name", modelData.id) }
            }
        }
    }
}
