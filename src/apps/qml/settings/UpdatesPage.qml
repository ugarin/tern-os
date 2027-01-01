import QtQuick 2.15
import Tern 1.0

Page {
    id: p
    property var w
    property var s: null
    property var dr: null
    property var fw: null
    property bool all: false
    readonly property int urgent: s ? s.list.filter(function (u) { return u.security }).length : 0

    title: "Updates and drivers"
    onVisibleChanged: if (visible) { be.updates(); if (!dr) be.drivers(); if (!fw) be.firmware() }
    Connections {
        target: be
        function onDone(tag, r) {
            if (tag === "updates" && r.list) p.s = r
            if (tag === "drivers") p.dr = r.list ? r : {list: []}
            if (tag === "firmware") p.fw = r.list ? r : {list: []}
            if (tag === "admin:update") be.updates()
            if (tag === "admin:driver") be.drivers()
        }
    }

    Card {
        Rw {
            icon: "tern-updates"
            title: !p.s ? "Checking…" : w.busy === "update" ? "Updating" : p.s.list.length ? p.s.list.length + (p.s.list.length === 1 ? " update" : " updates") + " ready" : p.s.age > 7 ? "Not checked for a while" : "Everything is up to date"
            sub: w.busy === "update" ? "This can take a while. You can keep working." : p.urgent ? p.urgent + " of them fix security holes" : p.s && p.s.age >= 0 ? (p.s.age ? "Last checked " + p.s.age + " days ago" : "Checked today") : "Connect to the internet and check"
            Btn { text: p.s && p.s.list.length ? "Install" : "Check now"; primary: true; busy: w.busy === "update"; onClicked: w.admin(["update"]) }
        }
        Rw { visible: !!p.s && p.s.restart; title: "Restart to finish"; sub: "Some updates only start working after a restart"; Btn { text: "Restart"; onClicked: be.launch("qdbus org.kde.ksmserver /KSMServer logout 1 1 0") } }
        Column {
            visible: !!p.s && p.s.list.length > 0
            width: parent.width
            spacing: 4
            Repeater {
                model: p.s ? (p.all ? p.s.list : p.s.list.slice(0, 5)) : []
                Row {
                    Tx { width: 320; text: modelData.name; font.pixelSize: 13; elide: Text.ElideRight; wrapMode: Text.NoWrap }
                    Tx { text: modelData.version + (modelData.security ? ", security" : ""); color: Th.dim; font.pixelSize: 13 }
                }
            }
            Btn { visible: !!p.s && p.s.list.length > 5 && !p.all; text: "Show all"; onClicked: p.all = true }
        }
        Tx { width: parent.width; text: "Security fixes also install by themselves in the background."; font.pixelSize: 12; color: Th.dim }
    }
    Card {
        Tx { text: "Drivers"; font.weight: Font.Bold }
        Tx { width: parent.width; color: Th.dim; font.pixelSize: 13; text: !p.dr ? "Looking at your hardware…" : p.dr.list.length ? "Your hardware already works with the built-in drivers. These can make it faster." : "No extra drivers needed. Everything runs on the built-in ones." }
        Repeater {
            model: p.dr ? p.dr.list : []
            Rw {
                title: modelData.device
                sub: modelData.package + (modelData.best ? ", recommended" : "")
                Btn { text: modelData.installed ? "Installed" : "Install"; enabled: !modelData.installed && w.busy === ""; busy: w.busy === "driver"; primary: modelData.best && !modelData.installed; onClicked: w.admin(["driver", modelData.package]) }
            }
        }
    }
    Card {
        Rw {
            title: "Firmware"
            sub: !p.fw ? "Checking…" : p.fw.list.length ? "New firmware for " + p.fw.list.join(", ") : "Nothing new for this PC"
            Btn { visible: !!p.fw && p.fw.list.length > 0; text: "Open App Store"; onClicked: be.launch("plasma-discover --mode update") }
        }
    }
}
