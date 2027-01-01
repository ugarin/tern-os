import QtQuick 2.15
import Tern 1.0

Page {
    id: p
    property var w
    property var s: null
    property string busy: ""

    title: "Fix problems"
    sub: "Something acting up? Start here. Nothing on this page touches your files."
    onVisibleChanged: if (visible) check()
    function check() { s = null; be.checkup() }
    function mend(what) {
        if (what === "sound") { busy = what; be.repair(what) }
        else w.admin(what === "clean" ? ["clean"] : ["fix", what])
    }
    Connections {
        target: be
        function onDone(tag, r) {
            if (tag === "checkup") p.s = r.list ? r : {list: []}
            if (tag === "repair") { p.busy = ""; toast.show(r.msg, r.ok); be.checkup() }
            if (tag === "admin:fix" || tag === "admin:clean") be.checkup()
        }
    }

    Card {
        Row {
            width: parent.width
            Tx { width: parent.width - again.width; text: "Check-up"; font.weight: Font.Bold; anchors.verticalCenter: parent.verticalCenter }
            Btn { id: again; text: "Check again"; busy: !p.s; onClicked: p.check() }
        }
        Repeater {
            model: p.s ? p.s.list : []
            Item {
                width: parent.width
                height: 44
                Rectangle { y: 17; width: 10; height: 10; radius: 5; color: modelData.ok ? Th.good : Th.warn }
                Column {
                    x: 26
                    width: parent.width - 130
                    anchors.verticalCenter: parent.verticalCenter
                    Tx { text: modelData.name; font.weight: Font.Medium }
                    Tx { width: parent.width; text: modelData.text; color: Th.dim; font.pixelSize: 12 }
                }
                Btn { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; visible: !modelData.ok && modelData.fix !== ""; text: "Fix"; primary: true; busy: p.busy === modelData.fix; onClicked: p.mend(modelData.fix) }
            }
        }
    }
    Card {
        Tx { text: "Restart one part"; font.weight: Font.Bold }
        Rw { icon: "tern-sound"; title: "No sound, or the wrong speaker"; Btn { text: "Restart sound"; busy: p.busy === "sound"; onClicked: p.mend("sound") } }
        Rw { icon: "tern-network"; title: "Wi-Fi or internet stopped"; Btn { text: "Restart network"; busy: w.busy === "fix"; onClicked: w.admin(["fix", "network"]) } }
        Rw { icon: "tern-bluetooth"; title: "Bluetooth can't find anything"; Btn { text: "Restart Bluetooth"; busy: w.busy === "fix"; onClicked: w.admin(["fix", "bluetooth"]) } }
        Rw { icon: "tern-printer"; title: "The printer is stuck"; sub: "Also clears everything waiting to print"; Btn { text: "Restart printing"; busy: w.busy === "fix"; onClicked: w.admin(["fix", "printing"]) } }
        Rw { icon: "tern-apps"; title: "The bar or dock looks wrong"; Btn { text: "Reset the bar"; busy: p.busy === "bar"; onClicked: { p.busy = "bar"; be.repair("bar") } } }
        Rw { icon: "tern-widgets"; title: "The desktop is frozen"; Btn { text: "Restart desktop"; busy: p.busy === "desktop"; onClicked: { p.busy = "desktop"; be.repair("desktop") } } }
        Rw { icon: "plasmadiscover"; title: "Apps won't install or update"; Btn { text: "Repair apps"; busy: w.busy === "fix"; onClicked: w.admin(["fix", "apps"]) } }
    }
    Card {
        Tx { text: "Bigger steps"; font.weight: Font.Bold }
        Rw { icon: "timeshift"; title: "Go back to a restore point"; sub: "Undoes system changes, keeps your files"; Btn { text: "Open"; onClicked: be.launch("timeshift-launcher") } }
        Rw { icon: "tern-power"; title: "Repair startup"; sub: "Rebuilds the files this PC starts from"; Btn { text: "Repair"; busy: w.busy === "fix"; onClicked: w.admin(["fix", "boot"]) } }
        Rw { icon: "org.kde.partitionmanager"; title: "Check a disk"; sub: "Health, speed and repair"; Btn { text: "Open"; onClicked: be.launch("gnome-disks") } }
        Tx { width: parent.width; color: Th.dim; font.pixelSize: 12; text: "If the PC won't start at all, pick Advanced options in the start menu, then recovery mode. You can also start from the Tern USB stick and copy your files off." }
    }
}
