import QtQuick 2.15
import Tern 1.0

Page {
    id: p
    property var w
    property var s: null
    readonly property var times: [[0, "Never"], [1, "1 minute"], [2, "2 minutes"], [5, "5 minutes"], [10, "10 minutes"], [15, "15 minutes"], [30, "30 minutes"], [60, "1 hour"], [120, "2 hours"]]

    title: p.s && p.s.battery ? "Battery and power" : "Power"
    onVisibleChanged: if (visible) be.power()
    Connections {
        target: be
        function onDone(tag, r) {
            if (tag === "power" && r.mode) p.s = r
            if (tag === "power-change") {
                if (r && r.msg) toast.show(r.msg, r.ok)
                be.power()
            }
        }
    }
    Timer { interval: 10000; repeat: true; running: p.visible && w.active; onTriggered: be.power() }

    Card {
        visible: !!p.s && !!p.s.battery
        Row {
            spacing: 18
            Tx { text: p.s && p.s.battery ? p.s.battery.level + "%" : ""; font.pixelSize: 40; font.weight: Font.Light }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Tx { text: p.s && p.s.battery ? (p.s.battery.charging ? "Charging" : "On battery") : ""; font.weight: Font.Medium }
                Tx { text: p.s && p.s.battery ? p.s.battery.left : ""; color: Th.dim; font.pixelSize: 13 }
            }
        }
        Bar { width: parent.width; value: p.s && p.s.battery ? p.s.battery.level / 100 : 0; fill: p.s && p.s.battery && p.s.battery.level < 15 ? Th.bad : Th.good }
        Tx {
            visible: !!p.s && !!p.s.battery && p.s.battery.health > 0
            text: p.s && p.s.battery ? "Holds " + Math.min(100, p.s.battery.health) + "% of what it could when new" : ""
            color: Th.dim
            font.pixelSize: 12
        }
    }
    Card {
        Tx { text: "Power mode"; font.weight: Font.Bold }
        Repeater {
            model: [["power-saver", "Power saver", "Slower, quieter and longer on battery"], ["balanced", "Balanced", "Right for most days"], ["performance", "Fast", "For games and heavy work. Not every PC offers it."]]
            Choice { label: modelData[1]; sub: modelData[2]; on: !!p.s && p.s.mode === modelData[0]; onPicked: be.setPowerMode(modelData[0]) }
        }
    }
    Card {
        Tx { text: p.s && p.s.battery ? "Plugged in" : "When nobody is using it"; font.weight: Font.Bold }
        Rw { title: "Turn the screen off after"; Pick { options: p.times; value: p.s ? p.s.acScreen : 0; onPicked: be.setIdle("AC", "screen", v) } }
        Rw { title: "Sleep after"; Pick { options: p.times; value: p.s ? p.s.acSleep : 0; onPicked: be.setIdle("AC", "sleep", v) } }
    }
    Card {
        visible: !!p.s && !!p.s.battery
        Tx { text: "On battery"; font.weight: Font.Bold }
        Rw { title: "Turn the screen off after"; Pick { options: p.times; value: p.s ? p.s.batScreen : 0; onPicked: be.setIdle("Battery", "screen", v) } }
        Rw { title: "Sleep after"; Pick { options: p.times; value: p.s ? p.s.batSleep : 0; onPicked: be.setIdle("Battery", "sleep", v) } }
    }
    Card {
        Rw { title: "Lid, power button and low battery"; Btn { text: "Open"; onClicked: be.kcm("kcm_powerdevilprofilesconfig") } }
        Rw { title: "Screen locking"; sub: "When the PC asks for your password again"; Btn { text: "Open"; onClicked: be.kcm("kcm_screenlocker") } }
    }
}
