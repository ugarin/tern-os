import QtQuick 2.15
import Tern 1.0

Page {
    id: p
    property var w
    property var s: null
    property string busy: ""

    title: "Bluetooth"
    onVisibleChanged: if (visible) be.bluetooth()
    Connections {
        target: be
        function onDone(tag, r) {
            if (tag === "bluetooth" && r.devices) p.s = r
            if (tag === "bluetooth-change") {
                p.busy = ""
                if (r && r.msg) toast.show(r.msg, r.ok)
                be.bluetooth()
            }
        }
    }
    Timer { interval: 5000; repeat: true; running: p.visible && w.active && !p.busy; onTriggered: be.bluetooth() }

    Card {
        Rw {
            icon: "tern-bluetooth"
            title: "Bluetooth"
            sub: !p.s ? "Checking…" : !p.s.card ? "This PC has no Bluetooth. A small USB adapter adds it." : p.s.on ? "Visible to your devices" : "Off"
            Sw { on: !!p.s && p.s.on; enabled: !!p.s && p.s.card; onToggled: { p.s = Object.assign({}, p.s, {on: v}); be.bluetoothPower(v) } }
        }
        Rw {
            visible: !!p.s && p.s.on
            title: "Add something new"
            sub: "Headphones, a mouse, a keyboard, a controller. Put it in pairing mode first."
            Btn { text: "Pair a device"; primary: true; onClicked: be.bluetoothDo("00:00:00:00:00:00", "pair") }
        }
    }
    Card {
        visible: !!p.s && p.s.on
        Tx { text: "Your devices"; font.weight: Font.Bold }
        Tx { visible: !!p.s && p.s.devices.filter(function (d) { return d.paired }).length === 0; text: "Nothing paired yet."; color: Th.dim; font.pixelSize: 13 }
        Repeater {
            model: p.s ? p.s.devices.filter(function (d) { return d.paired }) : []
            Rw {
                icon: ({"audio-headset": "tern-sound", "audio-headphones": "tern-sound", "audio-card": "tern-sound", "input-mouse": "tern-mouse", "input-keyboard": "tern-keyboard", "input-gaming": "tern-gamepad", "phone": "kdeconnect"})[modelData.kind] || "tern-bluetooth"
                title: modelData.name
                sub: (modelData.on ? "Connected" : "Not connected") + (modelData.battery >= 0 ? ", battery " + modelData.battery + "%" : "")
                Btn { text: "Remove"; onClicked: be.bluetoothDo(modelData.mac, "remove") }
                Btn {
                    text: modelData.on ? "Disconnect" : "Connect"
                    busy: p.busy === modelData.mac
                    onClicked: { p.busy = modelData.mac; be.bluetoothDo(modelData.mac, modelData.on ? "disconnect" : "connect") }
                }
            }
        }
    }
    Card {
        Rw { title: "Phone link"; sub: "Notifications, files and clipboard shared with your phone over Wi-Fi"; Btn { text: "Open"; onClicked: be.launch("kdeconnect-app") } }
    }
}
