import QtQuick 2.15
import QtQuick.Controls 2.15
import Tern 1.0

Win {
    id: w

    property string system: "all"
    property var apps: null         // search results
    property var app: null          // the one being looked at
    property var offer: null        // its files
    property string busy: ""
    property var jobs: []
    property string copied: ""
    readonly property var badge: ({
        "windows": ["Windows", "#2b7cd3"], "android": ["Android", "#3a9a3f"], "linux": ["Linux", "#e0861a"],
        "mac": ["Mac", "#5f7787"], "iphone": ["iPhone", "#8a5fb0"], "other": ["Archive", "#7a8288"]
    })

    function find() {
        var text = box.text.trim()
        if (!text) return
        if (/^https?:\/\//.test(text)) { get(text, "", ""); box.text = ""; return }
        apps = null; app = null; offer = null
        busy = "search"
        be.search(text, system)
    }
    function look(a) { app = a; offer = null; busy = "files"; be.files(a.id, system) }
    function get(url, name, sha) {
        var problem = be.add(url, name, sha)
        if (problem) toast.show(problem, false)
        else { toast.show("Download started", true); refresh() }
    }
    function refresh() { jobs = be.list() }

    title: "Downloader"
    width: 900
    height: 660
    minimumWidth: 760
    minimumHeight: 520
    Component.onCompleted: { refresh(); if (be.first) get(be.first, "", "") }
    onActiveChanged: if (active) copied = be.clipboard()

    Timer { interval: 500; running: true; repeat: true; onTriggered: w.refresh() }
    Connections {
        target: be
        function onDone(tag, r) {
            w.busy = ""
            if (r.ok === false) { toast.show("No answer. Check your internet connection.", false); return }
            if (tag === "search") {
                w.apps = r.apps
                if (r.problems.length) toast.show("No answer from " + r.problems.join(" and "), false)
            }
            if (tag === "files") w.offer = r
        }
    }

    component Tag: Gel {
        property string kind
        readonly property var b: w.badge[kind] || w.badge.other
        width: 66
        height: 18
        radius: 4
        tint: b[1]
        Text { anchors.centerIn: parent; text: parent.b[0]; color: "white"; font.family: Th.face; font.pixelSize: 10; font.bold: true }
    }

    // ---- top: one box for links and for searching
    Rectangle {
        id: top
        width: parent.width
        height: 92
        color: Th.side
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Th.edge; opacity: .5 }
        Row {
            x: 16
            y: 14
            spacing: 8
            Fld { id: box; width: w.width - 130; height: 30; placeholderText: "Paste a link, or type the name of an app"; onAccepted: w.find() }
            Btn { text: /^https?:/.test(box.text) ? "Download" : "Search"; primary: true; busy: w.busy === "search"; onClicked: w.find() }
        }
        Seg {
            x: 16
            y: 54
            options: [["all", "Everything"], ["windows", "Windows"], ["android", "Android"], ["linux", "Linux"], ["mac", "Mac"]]
            value: w.system
            onPicked: { w.system = v; if (w.app) w.look(w.app); else if (box.text && w.apps) w.find() }
        }
        Row {
            visible: w.copied !== "" && !box.text
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: 53
            spacing: 8
            Tx { anchors.verticalCenter: parent.verticalCenter; text: "You copied a link:"; color: Th.dim; font.pixelSize: 12 }
            Btn { text: "Download it"; onClicked: { w.get(w.copied, "", ""); w.copied = "" } }
        }
    }

    // ---- left: results or files
    Page {
        id: left
        anchors.top: top.bottom
        anchors.bottom: parent.bottom
        width: parent.width - 330
        title: w.app ? w.app.name : w.apps ? (w.apps.length ? "Found" : "Nothing found") : "Get an app"
        sub: w.app ? (w.offer && w.offer.version ? "Version " + w.offer.version + ", from " + w.app.from : w.app.from) : w.apps ? "" : ".exe  .msi  .apk  .deb  .rpm  .AppImage  .flatpakref  .dmg  .pkg  .ipa  .jar  .iso  .zip, or any other file"

        Row {
            visible: !!w.app
            spacing: 8
            Btn { text: "Back"; onClicked: { w.app = null; w.offer = null } }
            Btn { visible: !!w.offer; text: "Open the project page"; onClicked: be.open(w.offer.page) }
        }
        Row { visible: w.busy !== ""; spacing: 10; Spin {} Tx { text: "Looking..."; color: Th.dim } }
        Card {
            visible: !w.apps && !w.app && !w.busy
            Rw { icon: "tern-firewall"; title: "Where files come from"; sub: "Searches cover GitHub releases and F-Droid, where developers publish their own apps." }
            Rw { icon: "tern-run"; title: "Nothing opens by itself"; sub: "When a file is ready, App Runner shows what it is before it runs." }
            Rw { icon: "kdeconnect"; title: "Android apps"; sub: "They run on a phone, not on this PC. App Runner can install them over a cable." }
            Rw { icon: "plasmadiscover"; title: "Just want a Linux app?"; sub: "The App Store installs and updates those for you."; Btn { text: "Open"; onClicked: be.launch("plasma-discover") } }
        }
        Card {
            visible: !w.app && !!w.apps && w.apps.length > 0
            spacing: 0
            Repeater {
                model: w.app ? [] : w.apps || []
                Rectangle {
                    width: parent.width
                    height: 50
                    radius: 4
                    color: am.containsMouse ? Th.hover : "transparent"
                    Column {
                        x: 8
                        width: parent.width - 150
                        anchors.verticalCenter: parent.verticalCenter
                        Tx { width: parent.width; text: modelData.name; font.weight: Font.Bold; elide: Text.ElideRight; wrapMode: Text.NoWrap }
                        Tx { width: parent.width; text: modelData.about; color: Th.dim; font.pixelSize: 12; elide: Text.ElideRight; wrapMode: Text.NoWrap }
                    }
                    Column {
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: 130
                        Tx { width: parent.width; horizontalAlignment: Text.AlignRight; text: modelData.from; font.pixelSize: 11; color: Th.dim; elide: Text.ElideRight; wrapMode: Text.NoWrap }
                        Tx { width: parent.width; horizontalAlignment: Text.AlignRight; visible: modelData.stars >= 0; text: modelData.stars > 999 ? (modelData.stars / 1000).toFixed(1) + "k stars" : modelData.stars + " stars"; font.pixelSize: 11; color: Th.dim }
                    }
                    MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; onClicked: w.look(modelData) }
                }
            }
        }
        Tx { visible: !!w.offer && w.offer.files.length === 0; width: parent.width; color: Th.dim; text: "No ready-made files here for this system. Try another tab, or look at the project page." }
        Card {
            visible: !!w.offer && w.offer.files.length > 0
            Repeater {
                model: w.offer ? w.offer.files : []
                Item {
                    width: parent.width
                    height: 36
                    Tag { id: tg; kind: modelData.system; anchors.verticalCenter: parent.verticalCenter }
                    Column {
                        x: 76
                        width: parent.width - 186
                        anchors.verticalCenter: parent.verticalCenter
                        Tx { width: parent.width; text: modelData.name; elide: Text.ElideMiddle; wrapMode: Text.NoWrap }
                        Tx { visible: text !== ""; text: [modelData.size, modelData.note].filter(function (t) { return t }).join(", "); font.pixelSize: 11; color: Th.dim }
                    }
                    Btn { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "Download"; onClicked: w.get(modelData.url, modelData.name, modelData.sha) }
                }
            }
        }
    }

    // ---- right: what is on its way and what has arrived
    Rectangle {
        anchors.right: parent.right
        anchors.top: top.bottom
        anchors.bottom: parent.bottom
        width: 330
        color: Th.side
        Rectangle { width: 1; height: parent.height; color: Th.edge; opacity: .5 }
        Tx { x: 16; y: 14; text: "Downloads"; font.weight: Font.Bold; font.pixelSize: 15 }
        Tx { visible: w.jobs.length === 0; x: 16; y: 46; text: "Nothing yet."; color: Th.dim }
        ListView {
            id: lv
            anchors.fill: parent
            anchors.topMargin: 42
            clip: true
            spacing: 8
            model: w.jobs.length
            ScrollBar.vertical: Scroll {}
            delegate: Item {
                id: row
                readonly property var j: w.jobs[index] || {}
                x: 12
                width: 292
                height: body.height + 20
                Rectangle { anchors.fill: parent; radius: 5; color: Th.card; border.width: 1; border.color: Th.line }
                Column {
                    id: body
                    x: 10
                    y: 10
                    width: parent.width - 20
                    spacing: 6
                    Row {
                        spacing: 7
                        Tag { kind: row.j.system || "other" }
                        Tx { width: body.width - 73; text: row.j.name || ""; elide: Text.ElideMiddle; wrapMode: Text.NoWrap; font.weight: Font.Bold; font.pixelSize: 12 }
                    }
                    Bar { visible: ["running", "paused", "checking"].indexOf(row.j.state) >= 0; width: parent.width; value: row.j.part || 0; busy: row.j.state === "running" }
                    Tx { width: parent.width; text: row.j.text || ""; font.pixelSize: 11; color: row.j.state === "failed" ? Th.bad : Th.dim }
                    Tx { visible: row.j.state === "done" && !!row.j.checked; text: "Checksum matches"; font.pixelSize: 11; color: Th.good }
                    Row {
                        spacing: 6
                        Btn { visible: row.j.state === "done"; text: "Open"; primary: true; onClicked: be.openFile(row.j.path) }
                        Btn { visible: row.j.state === "done"; text: "Show"; onClicked: be.showFile(row.j.path) }
                        Btn { visible: row.j.state === "done"; text: "Clear"; onClicked: { be.forget(row.j.path); w.refresh() } }
                        Btn { visible: row.j.state === "running"; text: "Pause"; onClicked: be.act(row.j.id, "pause") }
                        Btn { visible: row.j.state === "paused" || row.j.state === "failed"; text: "Resume"; onClicked: be.act(row.j.id, "resume") }
                        Btn { visible: row.j.state !== "done"; text: "Cancel"; onClicked: be.act(row.j.id, "cancel") }
                    }
                }
            }
        }
    }
    Toast { id: toast }
}
