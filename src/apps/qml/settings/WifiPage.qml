import QtQuick 2.15
import QtQuick.Dialogs 1.3
import Tern 1.0

Page {
    id: p
    property var w
    property var s: null            // last answer from the network service
    property string joining: ""     // network being connected right now
    property string open: ""        // network whose password box is showing
    property string wrong: ""
    property var secret: null
    property bool scanning: false
    property string problem: ""

    title: "Wi-Fi and network"
    onVisibleChanged: if (visible) { be.wifi(); scan() }

    function scan() { scanning = true; be.wifiScan() }
    function join(n, password, user) {
        joining = n.ssid
        wrong = ""
        be.wifiJoin(n.ssid, n.security, password || "", user || "", false)
    }
    function bars(signal) { return signal > 75 ? "Strong" : signal > 50 ? "Good" : signal > 25 ? "Weak" : "Very weak" }

    Connections {
        target: be
        function onDone(tag, r) {
            if (tag === "wifi") {
                if (r.ok) p.s = r
                else { p.problem = r.msg; toast.show(r.msg, false) }
            } else if (tag === "wifi-scan") {
                p.scanning = false
                be.wifi()
            } else if (tag === "wifi-join") {
                var tried = p.joining
                p.joining = ""
                if (r.ok) { p.open = ""; hidden.visible = false }
                else if (r.wrong) { p.open = tried; p.wrong = tried }
                toast.show(r.msg, r.ok)
                be.wifi()
            } else if (tag === "wifi-change") {
                if (r.msg) toast.show(r.msg, r.ok)
                be.wifi()
                later.restart()
            } else if (tag === "wifi-password") {
                p.secret = r
            }
        }
    }
    Timer { id: later; interval: 2500; onTriggered: be.wifi() }
    Timer { interval: 12000; repeat: true; running: p.visible && w.active && !p.joining; onTriggered: p.scan() }

    Card {
        Rw {
            icon: "tern-network"
            title: "Wi-Fi"
            sub: !p.s ? p.problem || "Checking…" : !p.s.card ? "No Wi-Fi card found. A USB Wi-Fi stick or a cable works too." : p.s.blocked ? "Turned off by a switch or key on this PC" : p.s.on ? (p.s.current ? "Connected to " + p.s.current.ssid : "Not connected") : "Off"
            Spin { visible: p.scanning && p.s && p.s.on; size: 18; anchors.verticalCenter: parent.verticalCenter }
            Sw { on: !!p.s && p.s.on; enabled: !!p.s && p.s.card; onToggled: { p.s = Object.assign({}, p.s, {on: v}); be.wifiRadio(v) } }
        }
        Rw {
            visible: !!p.s && p.s.card === false
            title: "Is the card missing a driver?"
            Btn { text: "Look for drivers"; onClicked: w.page = "updates" }
        }
        Rw {
            visible: !!p.s && !!p.s.wired
            icon: "tern-network"
            title: "Cable"
            sub: p.s && p.s.wired ? "Connected, address " + p.s.wired.ip : ""
        }
        Rw {
            visible: !!p.s && p.s.internet === 2
            title: "This network wants you to sign in"
            sub: "Common in hotels, cafés and airports"
            Btn { text: "Open sign-in page"; primary: true; onClicked: be.open("http://neverssl.com") }
        }
    }

    Card {
        visible: !!p.s && p.s.on && p.s.card
        spacing: 2
        Tx { text: "Networks nearby"; font.weight: Font.Bold; bottomPadding: 6 }
        Tx { visible: !!p.s && p.s.networks.length === 0; text: p.scanning ? "Looking for networks…" : "Nothing in range."; color: Th.dim }
        Repeater {
            model: p.s ? p.s.networks : []
            Column {
                id: net
                readonly property var n: modelData
                readonly property bool shown: p.open === n.ssid
                width: parent.width

                Rectangle {
                    width: parent.width
                    height: 50
                    radius: 8
                    color: net.n.active ? Qt.rgba(Th.accent.r, Th.accent.g, Th.accent.b, .12) : hit.containsMouse ? Th.soft : "transparent"
                    Row {       // signal, drawn as four bars
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Repeater {
                            model: 4
                            Rectangle {
                                width: 4
                                height: 5 + index * 4
                                radius: 1
                                anchors.bottom: parent.bottom
                                color: net.n.signal > index * 25 ? Th.accent : Th.hover
                            }
                        }
                    }
                    Column {
                        x: 48
                        width: parent.width - 220
                        anchors.verticalCenter: parent.verticalCenter
                        Tx { width: parent.width; text: net.n.ssid; font.weight: Font.Medium; elide: Text.ElideRight; wrapMode: Text.NoWrap }
                        Tx {
                            font.pixelSize: 12
                            color: Th.dim
                            text: (net.n.active ? "Connected, " : net.n.saved ? "Saved, " : "") + p.bars(net.n.signal).toLowerCase() + ", " + net.n.band + (net.n.security === "open" ? ", no password" : "")
                        }
                    }
                    MouseArea {
                        id: hit
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (p.joining) return
                            p.secret = null
                            if (net.n.active) p.open = net.shown ? "" : net.n.ssid
                            else if (net.n.saved || net.n.security === "open") p.join(net.n)
                            else { p.open = net.shown ? "" : net.n.ssid; pass.text = "" }
                        }
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        Spin { visible: p.joining === net.n.ssid; anchors.verticalCenter: parent.verticalCenter }
                        Btn { visible: net.n.saved && !net.n.active && hit.containsMouse; text: "Forget"; onClicked: be.wifiForget(net.n.ssid) }
                        Btn { visible: net.n.active; text: "Disconnect"; onClicked: be.wifiLeave() }
                    }
                }

                // password box for a new network
                Column {
                    visible: net.shown && !net.n.active
                    x: 48
                    width: parent.width - 60
                    spacing: 8
                    topPadding: 6
                    bottomPadding: 12
                    onVisibleChanged: if (visible) (who.visible ? who : pass).forceActiveFocus()
                    Tx { visible: p.wrong === net.n.ssid; text: "That password did not work."; color: Th.bad; font.pixelSize: 13 }
                    Fld { id: who; visible: net.n.security === "enterprise"; width: 300; placeholderText: "User name" }
                    Row {
                        spacing: 8
                        Fld {
                            id: pass
                            width: 300
                            placeholderText: "Password"
                            echoMode: show.on ? TextInput.Normal : TextInput.Password
                            onAccepted: if (ok.enabled) p.join(net.n, text, who.text)
                        }
                        Btn {
                            id: ok
                            text: "Connect"
                            primary: true
                            enabled: pass.text.length >= (net.n.security === "wep" ? 5 : net.n.security === "enterprise" ? 1 : 8)
                            busy: p.joining === net.n.ssid
                            onClicked: p.join(net.n, pass.text, who.text)
                        }
                    }
                    Row {
                        spacing: 10
                        Sw { id: show; onToggled: on = v }
                        Tx { anchors.verticalCenter: parent.verticalCenter; text: "Show password"; font.pixelSize: 13 }
                    }
                }

                // details of the network in use
                Column {
                    visible: net.shown && net.n.active
                    x: 48
                    width: parent.width - 60
                    spacing: 6
                    topPadding: 6
                    bottomPadding: 12
                    Repeater {
                        model: [["Address", net.n.ip], ["Router", net.n.gateway], ["DNS", net.n.dns], ["Band", net.n.band], ["Signal", net.n.signal + "%"]]
                        Row {
                            Tx { width: 90; text: modelData[0]; color: Th.dim; font.pixelSize: 13 }
                            Tx { text: modelData[1] || "–"; font.pixelSize: 13 }
                        }
                    }
                    Row {
                        visible: !!p.secret && p.secret.ssid === net.n.ssid
                        Tx { width: 90; text: "Password"; color: Th.dim; font.pixelSize: 13 }
                        Tx { text: p.secret ? p.secret.password || "Not stored here" : ""; font.pixelSize: 13; font.family: "DejaVu Sans Mono" }
                    }
                    Row {
                        spacing: 8
                        topPadding: 4
                        Btn { text: p.secret ? "Hide password" : "Show password"; onClicked: p.secret ? p.secret = null : be.wifiPassword(net.n.ssid) }
                        Btn { text: "Forget this network"; danger: true; onClicked: { p.open = ""; be.wifiForget(net.n.ssid) } }
                    }
                }
            }
        }
        Row {
            spacing: 8
            topPadding: 8
            Btn { text: "Hidden network"; onClicked: hidden.visible = !hidden.visible }
            Btn { text: "Look again"; busy: p.scanning; onClicked: p.scan() }
        }
        Column {
            id: hidden
            visible: false
            spacing: 8
            topPadding: 8
            Fld { id: hname; width: 300; placeholderText: "Network name" }
            Fld { id: hpass; width: 300; placeholderText: "Password, if it has one"; echoMode: TextInput.Password }
            Btn {
                text: "Connect"
                primary: true
                enabled: hname.text !== "" && (hpass.text === "" || hpass.text.length >= 8)
                busy: p.joining !== "" && p.joining === hname.text
                onClicked: { p.joining = hname.text; be.wifiJoin(hname.text, hpass.text ? "wpa" : "open", hpass.text, "", true) }
            }
        }
    }

    Card {
        visible: !!p.s && p.s.card
        Rw {
            title: "Share the internet from this PC"
            sub: p.s && p.s.hotspot ? "Hotspot is on" : "Turns this PC into a Wi-Fi hotspot. Needs a cable or a second Wi-Fi card for the internet itself."
            Sw { on: !!p.s && p.s.hotspot; enabled: on || hp.text.length >= 8; onToggled: be.hotspot(v, hn.text, hp.text) }
        }
        Row {
            visible: !!p.s && !p.s.hotspot
            spacing: 8
            Fld { id: hn; width: 200; text: be.hotspotName(); placeholderText: "Hotspot name" }
            Fld { id: hp; width: 240; placeholderText: "Password, 8 or more characters" }
        }
    }

    Card {
        Rw {
            title: "VPN"
            sub: "Add the .ovpn or WireGuard .conf file you got from work, school or a VPN service"
            Btn { text: "Add a file"; onClicked: file.open() }
        }
        Repeater {
            model: p.s ? p.s.vpn : []
            Rw {
                title: modelData.name
                sub: modelData.on ? "Connected" : ""
                Btn { text: "Remove"; onClicked: be.vpn(modelData.uuid, "delete") }
                Sw { on: modelData.on; onToggled: be.vpn(modelData.uuid, v ? "up" : "down") }
            }
        }
        Rw {
            title: "More network settings"
            sub: "Fixed addresses, proxies and mobile broadband"
            Btn { text: "Open"; onClicked: be.kcm("kcm_networkmanagement") }
        }
    }
    FileDialog { id: file; title: "Choose a VPN file"; nameFilters: ["VPN files (*.ovpn *.conf)"]; onAccepted: be.vpnImport(be.local(String(fileUrl))) }
}
