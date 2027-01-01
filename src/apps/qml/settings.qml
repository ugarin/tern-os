import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Dialogs 1.3
import Tern 1.0
import "settings"

Win {
    id: w

    readonly property var win: w // pages keep it as "w"
    property string page: be.first
    property var info: null
    property var look: be.look()
    property var bar: ({
        "id": 0,
        "h": 62,
        "loc": "bottom",
        "hide": "none",
        "glass": true,
        "float": true,
        "mag": true
    })
    property var users: be.users()
    property var uo: be.userOpts()
    property string busy: ""
    property var lk: be.lock()
    property string btn: be.buttons()
    property var pf: be.perf()
    property bool fw: be.fw()
    property var cities: []
    property var sty: be.style()
    property var bi: be.items()
    // a row with an empty page name leaves a gap between groups
    readonly property var nav: [["home", "Overview", "computer"], [""], ["wifi", "Wi-Fi and network", "tern-network"], ["bluetooth", "Bluetooth", "tern-bluetooth"], ["sound", "Sound", "tern-sound"], ["display", "Display", "tern-display"], ["power", "Battery and power", "tern-power"], ["input", "Mouse and keyboard", "tern-mouse"], ["devices", "Printers and phone", "tern-printer"], [""], ["look", "Appearance", "kolourpaint"], ["bar", "Dock and taskbar", "tern-apps"], ["widgets", "Widgets", "tern-widgets"], ["saver", "Screen saver", "tern-saver"], [""], ["users", "Family and users", "tern-users"], ["region", "Language and time", "tern-calendar"], ["access", "Accessibility", "tern-about"], ["apps", "Apps and defaults", "plasmadiscover"], [""], ["updates", "Updates and drivers", "tern-updates"], ["storage", "Storage and backup", "org.kde.partitionmanager"], ["security", "Security", "tern-firewall"], ["perf", "Performance", "tern-performance"], ["fix", "Fix problems", "tern-toolbox"], ["about", "About", "tern-help"]]
    readonly property var index: [["Dark mode", "look", "theme night"], ["Accent colour", "look", "color"], ["Clear or tinted glass", "look", "transparent opacity liquid readability"], ["Liquid glass or jelly style", "look", "retro glossy material theme gloss"], ["Control Center on the bar", "bar", "music weather"], ["Wallpaper", "look", "background picture"], ["Layout: dock or taskbar", "bar", "taskbar dock"], ["Dock size", "bar", "taskbar height"], ["Hide the taskbar", "bar", "autohide"], ["Window buttons", "bar", "close minimise left right"], ["Desktop widgets", "widgets", "home screen"], ["Lock screen widgets", "widgets", "clock"], ["Weather city", "widgets", "location"], ["Add a person", "users", "family account child"], ["Guest account", "users", ""], ["Change password", "users", ""], ["Wi-Fi", "wifi", "internet network wireless password"], ["Hotspot", "wifi", "share internet tether"], ["VPN", "wifi", "openvpn wireguard"], ["Bluetooth", "bluetooth", "headphones pair controller"], ["Volume", "sound", "loud speaker audio"], ["Microphone", "sound", "input mic"], ["Brightness", "display", "screen dim light"], ["Resolution", "display", "screen monitor"], ["Refresh rate", "display", "hz"], ["Text and button size", "display", "scale zoom dpi"], ["Night light", "display", "blue warm"], ["Printers", "kcm_printer_manager", "scanner"], ["Keyboard languages", "input", "layout serbian cyrillic"], ["Mouse speed", "input", "pointer scroll"], ["Touchpad", "input", "tap"], ["Sleep and screen off", "power", "battery idle"], ["Power mode", "power", "fast saver"], ["Language", "region", "translation srpski"], ["Date and time", "region", "clock timezone"], ["Notifications", "kcm_notifications", "alerts do not disturb"], ["Default apps", "kcm_componentchooser", "browser"], ["Apps that start with the PC", "kcm_autostart", "startup"], ["Keyboard shortcuts", "kcm_keys", "hotkeys"], ["Screen reader", "access", "blind voice"], ["Magnifier", "access", "zoom"], ["On-screen keyboard", "access", "touch"], ["Screen time", "users", "parental limits kids"], ["Updates", "updates", "upgrade"], ["Drivers", "updates", "nvidia graphics"], ["Free up space", "storage", "disk clean trash"], ["Back up files", "storage", "backup copy"], ["Restore points", "fix", "undo timeshift"], ["No sound", "fix", "repair"], ["No internet", "fix", "repair"], ["Firewall", "security", ""], ["Fingerprint", "kcm_users", "login"], ["Virtual desktops", "kcm_kwin_virtualdesktops", "workspaces"], ["Screen edges", "kcm_kwinscreenedges", "hot corners"], ["Screen saver", "saver", "pipes toasters"], ["AI and Claude", "apps", "artificial intelligence chatbot"], ["Brushed metal", "look", "material pinstripes aqua"], ["Speed", "perf", "slow fast"]]

    function refreshUsers() {
        users = be.users();
        uo = be.userOpts();
    }

    function admin(a, s) {
        busy = a[0];
        be.admin(a, s || "");
    }

    title: "Control Panel"
    width: 1060
    height: 740
    minimumWidth: 880
    minimumHeight: 560
    Component.onCompleted: {
        be.loadInfo();
        if (page === "bar")
            bar = be.bar();

    }
    onPageChanged: {
        if (page === "bar")
            bar = be.bar();

        if (page === "home" || page === "about")
            be.loadInfo();

        if (page === "users")
            refreshUsers();

    }

    Connections {
        function onDone(tag, r) {
            if (tag === "info") {
                w.info = r;
                return ;
            }
            if (tag === "city") {
                w.cities = r.length ? r : [];
                if (!r.length)
                    toast.show("No city found. Check the spelling and your connection.", false);

                return ;
            }
            w.busy = "";
            if (tag === "look") {
                w.look = be.look();
                return ;
            }
            if (tag === "style") {
                w.sty = be.style();
                w.look = be.look();
                w.btn = be.buttons();
            }
            if (tag === "layout") {
                w.look = be.look();
                w.btn = be.buttons();
                w.bar = be.bar();
            }
            if (tag === "perf")
                w.pf = be.perf();

            if (tag.indexOf("admin:") === 0) {
                w.refreshUsers();
                w.fw = be.fw();
                if (r.ok)
                    sheet.visible = false;

            }
            if (r.msg)
                toast.show(r.msg, r.ok);

        }

        target: be
    }

    Timer {
        interval: 4000
        running: w.page === "home" && w.active
        repeat: true
        onTriggered: be.loadInfo()
    }
    // ---- sidebar

    Rectangle {
        id: side

        width: 244
        height: parent.height
        color: Th.side

        Fld {
            id: q

            x: 12
            y: 16
            width: parent.width - 24
            placeholderText: "Find a setting"
        }

        Flickable {
            id: menu

            anchors.fill: parent
            anchors.topMargin: 64
            contentHeight: list.height + 16
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: list

                x: 12
                width: parent.width - 34
                spacing: 1

                Repeater {
                    model: q.text === "" ? w.nav : []

                    Rectangle {
                        readonly property bool on: w.page === modelData[0]

                        width: parent.width
                        height: modelData[0] ? 31 : 11
                        radius: 5
                        color: !modelData[0] || on ? "transparent" : nm.containsMouse ? Th.soft : "transparent"
                        activeFocusOnTab: modelData[0] !== ""
                        border.width: activeFocus && !on ? 2 : 0
                        border.color: Th.accent
                        onOnChanged: {
                            if (on && menu.height > 100) {
                                menu.contentY = Math.max(0, Math.min(menu.contentY, y), y + height - menu.height);
                            }
                        }
                        Keys.onReturnPressed: w.page = modelData[0]

                        Gel {
                            visible: parent.on
                            anchors.fill: parent
                            radius: 5
                            tint: Th.accent
                        }

                        Ic {
                            x: 8
                            visible: !!modelData[0]
                            name: modelData[2] || ""
                            size: 22
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Tx {
                            x: 40
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData[1] || ""
                            color: parent.on ? "white" : Th.ink
                            font.pixelSize: 13
                            font.weight: parent.on ? Font.DemiBold : Font.Normal
                        }

                        MouseArea {
                            id: nm

                            anchors.fill: parent
                            enabled: !!modelData[0]
                            hoverEnabled: true
                            onClicked: w.page = modelData[0]
                        }

                    }

                }

                Repeater {
                    model: q.text === "" ? [] : w.index.filter(function(i) {
                        return (i[0] + " " + i[2]).toLowerCase().indexOf(q.text.toLowerCase()) >= 0;
                    }).slice(0, 14)

                    Rectangle {
                        width: parent.width
                        height: 36
                        radius: 8
                        color: fm.containsMouse ? Th.soft : "transparent"

                        Tx {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData[0]
                            font.pixelSize: 13
                        }

                        MouseArea {
                            id: fm

                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                var t = modelData[1];
                                q.text = "";
                                if (t.indexOf("kcm") === 0)
                                    be.kcm(t);
                                else
                                    w.page = t;
                            }
                        }

                    }

                }

                Tx {
                    visible: q.text !== "" && list.children.length < 3
                    text: "Nothing found."
                    color: Th.dim
                    leftPadding: 12
                }

            }

            ScrollBar.vertical: Scroll {
            }

        }

    }

    Item {
        anchors.left: side.right
        anchors.right: parent.right
        height: parent.height

        // ---- overview
        Page {
            visible: w.page === "home"
            anchors.fill: parent
            title: "This PC"

            Card {
                Row {
                    width: parent.width
                    spacing: 20

                    Ic {
                        name: "computer"
                        size: 96
                    }

                    Column {
                        width: parent.width - 116
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3

                        Tx {
                            text: w.info ? w.info.host : "This PC"
                            font.pixelSize: 20
                            font.weight: Font.Bold
                        }

                        Tx {
                            width: parent.width
                            text: w.info ? w.info.cpu + ", " + w.info.cores + " cores" : ""
                            color: Th.dim
                            font.pixelSize: 13
                        }

                        Tx {
                            width: parent.width
                            text: w.info ? w.info.gpu : ""
                            color: Th.dim
                            font.pixelSize: 13
                            maximumLineCount: 1
                            elide: Text.ElideRight
                        }

                    }

                }

            }

            Row {
                width: parent.width
                spacing: 14

                Card {
                    width: (parent.width - 14) / 2

                    Tx {
                        text: "Memory"
                        font.weight: Font.Bold
                    }

                    Bar {
                        width: parent.width
                        value: w.info ? w.info.ramUsed / w.info.ram : 0
                        fill: "#bf778c"
                    }

                    Tx {
                        text: w.info ? w.info.ramUsed.toFixed(1) + " of " + w.info.ram.toFixed(1) + " GB in use" : ""
                        color: Th.dim
                        font.pixelSize: 12
                    }

                }

                Card {
                    width: (parent.width - 14) / 2

                    Tx {
                        text: "Storage"
                        font.weight: Font.Bold
                    }

                    Bar {
                        width: parent.width
                        value: w.info ? w.info.diskUsed / w.info.disk : 0
                        fill: "#e2a53c"
                    }

                    Tx {
                        text: w.info ? w.info.diskUsed.toFixed(0) + " of " + w.info.disk.toFixed(0) + " GB in use" : ""
                        color: Th.dim
                        font.pixelSize: 12
                    }

                }

            }

            Card {
                Rw {
                    icon: "kolourpaint"
                    title: "Dark mode"
                    sub: "Easier on the eyes at night"

                    Sw {
                        on: w.look.dark
                        onToggled: be.setDark(v)
                    }

                }

                Rw {
                    icon: "tern-users"
                    title: "Family and users"
                    sub: w.users.length + (w.users.length === 1 ? " person" : " people") + " on this PC"

                    Btn {
                        text: "Manage"
                        onClicked: w.page = "users"
                    }

                }

                Rw {
                    icon: "tern-updates"
                    title: "Updates"
                    sub: "Keep apps and security fixes current"

                    Btn {
                        text: "Open"
                        onClicked: w.page = "updates"
                    }

                }

                Rw {
                    icon: "utilities-system-monitor"
                    title: "Task manager"
                    sub: "See what is running and stop stuck apps"

                    Btn {
                        text: "Open"
                        onClicked: be.launch("plasma-systemmonitor")
                    }

                }

            }
            // ---- appearance

        }

        Page {
            visible: w.page === "look"
            anchors.fill: parent
            title: "Appearance"

            Card {
                Tx {
                    text: "Mode"
                    font.weight: Font.Bold
                }

                Row {
                    spacing: 16

                    Repeater {
                        model: [[false, "Light"], [true, "Dark"]]

                        Column {
                            spacing: 8

                            Rectangle {
                                width: 190
                                height: 118
                                radius: 6
                                border.width: w.look.dark === modelData[0] ? 3 : 1
                                border.color: w.look.dark === modelData[0] ? Th.accent : Th.line
                                color: "transparent"

                                Image {
                                    anchors.fill: parent
                                    anchors.margins: 5
                                    source: "file:///usr/share/wallpapers/" + (modelData[0] ? "TernDeep" : "TernFlow") + "/contents/screenshot.jpg"
                                    fillMode: Image.PreserveAspectCrop

                                    Rectangle {
                                        x: 34
                                        y: 24
                                        width: 112
                                        height: 62
                                        radius: 7
                                        color: modelData[0] ? "#292f31" : "white"

                                        Row {
                                            x: 7
                                            y: 6
                                            spacing: 3

                                            Repeater {
                                                model: ["#ff6159", "#ffbd2e", "#2fcb55"]

                                                Rectangle {
                                                    width: 6
                                                    height: 6
                                                    radius: 3
                                                    color: modelData
                                                }

                                            }

                                        }

                                        Rectangle {
                                            x: 8
                                            y: 22
                                            width: 60
                                            height: 5
                                            radius: 2
                                            color: Th.accent
                                        }

                                        Rectangle {
                                            x: 8
                                            y: 33
                                            width: 90
                                            height: 4
                                            radius: 2
                                            color: modelData[0] ? "#4a5355" : "#e0e6e8"
                                        }

                                        Rectangle {
                                            x: 8
                                            y: 42
                                            width: 76
                                            height: 4
                                            radius: 2
                                            color: modelData[0] ? "#4a5355" : "#e0e6e8"
                                        }

                                    }

                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: be.setDark(modelData[0])
                                }

                            }

                            Tx {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData[1]
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }

                        }

                    }

                }

            }

            Card {
                Tx {
                    text: "Material"
                    font.weight: Font.Bold
                }

                Row {
                    spacing: 14
                    width: parent.width

                    Repeater {
                        model: [["glass", "Liquid glass", "Bends the light behind it", "TernDay"], ["jelly", "Jelly", "Pinstripes and gel buttons", "TernFlow"], ["metal", "Brushed metal", "Like the good hi-fi", "TernDeep"], ["solid", "Solid", "Plain and quickest", "TernMist"]]

                        Rectangle {
                            width: (parent.width - 42) / 4
                            height: 168
                            radius: 6
                            color: Th.soft
                            border.width: w.sty.style === modelData[0] ? 3 : 0
                            border.color: Th.accent

                            Image {
                                x: 8
                                y: 8
                                width: parent.width - 16
                                height: 104
                                source: "file:///usr/share/wallpapers/" + modelData[3] + "/contents/screenshot.jpg"
                                fillMode: Image.PreserveAspectCrop

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: parent.width * 0.76
                                    height: 44
                                    radius: 8
                                    color: ["#40ffffff", "#e6f4f7fa", "#c3c8cc", "#fcfdfd"][index]
                                    border.width: 1
                                    border.color: index === 0 ? "#d9ffffff" : "#66000000"
                                    clip: true

                                    Rectangle {
                                        visible: index < 3
                                        x: 5
                                        y: 2
                                        width: parent.width - 10
                                        height: 17
                                        radius: 7
                                        color: "white"
                                        opacity: [0.28, 0.85, 0.35][index] || 0
                                    }

                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 7

                                        Repeater {
                                            model: ["#ff6159", "#ffbd2e", "#2fcb55"]

                                            Rectangle {
                                                width: 15
                                                height: 15
                                                radius: 7.5
                                                color: modelData
                                                border.width: 1
                                                border.color: Qt.darker(modelData, 1.4)

                                                Rectangle {
                                                    x: 3
                                                    y: 1
                                                    width: 9
                                                    height: 6
                                                    radius: 4
                                                    color: "white"
                                                    opacity: 0.7
                                                }

                                            }

                                        }

                                    }

                                }

                            }

                            Tx {
                                x: 12
                                y: 120
                                text: modelData[1]
                                font.weight: Font.Bold
                            }

                            Tx {
                                x: 12
                                y: 141
                                width: parent.width - 20
                                text: modelData[2]
                                font.pixelSize: 11
                                color: Th.dim
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    w.busy = "style";
                                    be.setStyle(modelData[0]);
                                }
                            }

                        }

                    }

                }

                Rw {
                    visible: w.sty.style === "glass"
                    title: "Glass"
                    sub: "How much of the picture shows through bars, menus and widgets"

                    Row {
                        spacing: 8

                        Tx {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Clear"
                            color: Th.dim
                            font.pixelSize: 12
                        }

                        Sld {
                            from: 0
                            to: 1
                            value: w.sty.tint === undefined ? 0.35 : w.sty.tint
                            onPressedChanged: {
                                if (!pressed) {
                                    be.setGlass("tint", value);
                                }
                            }
                        }

                        Tx {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Tinted"
                            color: Th.dim
                            font.pixelSize: 12
                        }

                    }

                }

                Rw {
                    visible: w.sty.style !== "solid"
                    title: "Light bending"

                    Sld {
                        from: 0
                        to: 2
                        value: w.sty.bend
                        onPressedChanged: {
                            if (!pressed) {
                                be.setGlass("bend", value);
                            }
                        }
                    }

                }

                Rw {
                    visible: w.sty.style !== "solid"
                    title: "Gloss"

                    Sld {
                        from: 0
                        to: 2
                        value: w.sty.gloss
                        onPressedChanged: {
                            if (!pressed) {
                                be.setGlass("gloss", value);
                            }
                        }
                    }

                }

                Rw {
                    title: "Rounded window corners"

                    Sld {
                        from: 0
                        to: 22
                        stepSize: 1
                        value: w.sty.radius
                        onPressedChanged: {
                            if (!pressed) {
                                be.setGlass("radius", value);
                            }
                        }
                    }

                }

            }

            Card {
                Tx {
                    text: "Accent colour"
                    font.weight: Font.Bold
                }

                Row {
                    spacing: 14

                    Repeater {
                        model: be.accents

                        Rectangle {
                            width: 34
                            height: 34
                            radius: 17
                            color: modelData
                            scale: am.containsMouse ? 1.1 : 1

                            Rectangle {
                                visible: w.look.accent === modelData
                                anchors.centerIn: parent
                                width: 12
                                height: 12
                                radius: 6
                                color: "white"
                            }

                            MouseArea {
                                id: am

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: be.setAccent(modelData)
                            }

                            Behavior on scale {
                                NumberAnimation {
                                    duration: 100
                                }

                            }

                        }

                    }

                }

            }

            Card {
                Row {
                    width: parent.width

                    Tx {
                        text: "Wallpaper"
                        font.weight: Font.Bold
                        width: parent.width - tgt.width
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Seg {
                        id: tgt

                        options: [["desk", "Desktop"], ["lock", "Lock screen"]]
                        value: "desk"
                        onPicked: value = v
                    }

                }

                Flow {
                    width: parent.width
                    spacing: 12

                    Repeater {
                        model: w.look.walls

                        Rectangle {
                            width: 170
                            height: 106
                            radius: 6
                            color: Th.soft
                            clip: true

                            Image {
                                anchors.fill: parent
                                source: modelData.thumb
                                fillMode: Image.PreserveAspectCrop
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: "transparent"
                                border.width: 3
                                border.color: Th.accent
                                visible: wm.containsMouse
                            }

                            MouseArea {
                                id: wm

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: tgt.value === "desk" ? be.setWall(modelData.id) : be.setLockWall(modelData.id)
                            }

                        }

                    }

                    Rectangle {
                        width: 170
                        height: 106
                        radius: 6
                        color: pm.containsMouse ? Th.hover : Th.soft

                        Column {
                            anchors.centerIn: parent

                            Tx {
                                text: "+"
                                font.pixelSize: 28
                                anchors.horizontalCenter: parent.horizontalCenter
                            }

                            Tx {
                                text: "Your own picture"
                                font.pixelSize: 12
                            }

                        }

                        MouseArea {
                            id: pm

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: pic.open()
                        }

                    }

                }

            }

            Card {
                Rw {
                    title: "More looks"
                    sub: "Fonts, cursors, window effects and night light"

                    Btn {
                        text: "Fonts"
                        onClicked: be.kcm("kcm_fonts")
                    }

                    Btn {
                        text: "Cursors"
                        onClicked: be.kcm("kcm_cursortheme")
                    }

                    Btn {
                        text: "Effects"
                        onClicked: be.kcm("kcm_kwin_effects")
                    }

                    Btn {
                        text: "Night light"
                        onClicked: w.page = "display"
                    }

                }

            }

        }
        // ---- dock

        Page {
            visible: w.page === "bar"
            anchors.fill: parent
            title: "Dock and taskbar"
            sub: "Your pinned apps stay when you switch."

            Row {
                spacing: 14
                width: parent.width

                Repeater {
                    model: [["dock", "Dock", "Menu bar on top, floating dock below."], ["taskbar", "Taskbar", "One bar with apps in the middle."], ["classic", "Classic", "One bar with apps on the left."]]

                    Rectangle {
                        width: (parent.width - 28) / 3
                        height: 212
                        radius: 6
                        color: Th.card
                        border.width: w.look.layout === modelData[0] ? 3 : 1
                        border.color: w.look.layout === modelData[0] ? Th.accent : Th.line

                        Image {
                            id: im

                            x: 10
                            y: 10
                            width: parent.width - 20
                            height: 112
                            source: "file:///usr/share/wallpapers/" + (w.look.dark ? "TernDeep" : "TernFlow") + "/contents/screenshot.jpg"
                            fillMode: Image.PreserveAspectCrop

                            Rectangle {
                                visible: index === 0
                                width: parent.width
                                height: 8
                                color: "#ccffffff"
                            }

                            Rectangle {
                                visible: index === 0
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 92
                                width: 116
                                height: 15
                                radius: 5
                                color: "#ccffffff"
                            }

                            Rectangle {
                                visible: index > 0
                                y: 97
                                width: parent.width
                                height: 15
                                color: "#ccffffff"
                            }

                            Row {
                                y: index === 0 ? 95 : 100
                                x: index === 2 ? 6 : (parent.width - width) / 2
                                spacing: 4

                                Repeater {
                                    model: ["#5da0c4", "#419cc9", "#d4543d", "#b15772", "#c8523d", "#101619", "#627175"]

                                    Rectangle {
                                        width: 9
                                        height: 9
                                        radius: 3
                                        color: modelData
                                    }

                                }

                            }

                        }

                        Tx {
                            x: 14
                            y: 132
                            text: modelData[1]
                            font.weight: Font.Bold
                        }

                        Tx {
                            x: 14
                            y: 153
                            width: parent.width - 28
                            text: modelData[2]
                            font.pixelSize: 12
                            color: Th.dim
                        }

                        Spin {
                            visible: w.busy === "layout" && im.pick
                            anchors.centerIn: im
                            size: 30
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            enabled: w.busy === ""
                            onClicked: {
                                w.busy = "layout";
                                be.setLayout(modelData[0]);
                            }
                        }

                    }

                }

            }

            Card {
                Rw {
                    title: "Size"
                    sub: w.bar.h + " pixels"

                    Sld {
                        from: 36
                        to: 100
                        stepSize: 2
                        value: w.bar.h
                        onPressedChanged: {
                            if (!pressed) {
                                be.barHeight(value);
                                w.bar = Object.assign({
                                }, w.bar, {
                                    "h": value
                                });
                            }
                        }
                    }

                }

                Rw {
                    title: "Position on screen"

                    Seg {
                        options: [["left", "Left"], ["bottom", "Bottom"], ["right", "Right"]]
                        value: w.bar.loc
                        onPicked: {
                            be.barPlace(v);
                            w.bar = Object.assign({
                            }, w.bar, {
                                "loc": v
                            });
                        }
                    }

                }

                Rw {
                    title: "Hiding"

                    Seg {
                        options: [["none", "Always show"], ["dodgewindows", "Dodge windows"], ["autohide", "Hide"]]
                        value: w.bar.hide
                        onPicked: {
                            be.barHide(v);
                            w.bar = Object.assign({
                            }, w.bar, {
                                "hide": v
                            });
                        }
                    }

                }

                Rw {
                    title: "Glass effect"
                    sub: "See-through background"

                    Sw {
                        on: w.bar.glass !== false
                        onToggled: {
                            w.busy = "layout";
                            be.barStyle(w.bar.id, v, w.bar["float"]);
                        }
                    }

                }

                Rw {
                    title: "Floating"
                    sub: "Leaves a gap around the bar"

                    Sw {
                        on: w.bar["float"] === true
                        onToggled: {
                            w.busy = "layout";
                            be.barStyle(w.bar.id, w.bar.glass !== false, v);
                        }
                    }

                }

            }

            Card {
                Tx {
                    text: "On the bar"
                    font.weight: Font.Bold
                }

                Repeater {
                    model: [["music", "Now playing", "Only while something plays"], ["weather", "Weather", ""], ["control", "Control Center", "Wi-Fi, sound, focus and more"], ["tray", "System icons", ""], ["date", "Date next to the clock", ""]]

                    Rw {
                        title: modelData[1]
                        sub: modelData[2]

                        Sw {
                            on: w.bi[modelData[0]]
                            enabled: w.busy === ""
                            onToggled: {
                                w.busy = "layout";
                                var o = {
                                };
                                o[modelData[0]] = v;
                                w.bi = Object.assign({
                                }, w.bi, o);
                                be.setItem(modelData[0], v);
                            }
                        }

                    }

                }

            }

            Card {
                Rw {
                    title: "Window buttons"

                    Seg {
                        options: [["gel", "Jelly, left"], ["gel-right", "Jelly, right"], ["circles", "Dots, left"], ["circles-right", "Dots, right"], ["flat", "Flat"]]
                        value: w.btn
                        onPicked: {
                            be.setButtons(v);
                            w.btn = v;
                        }
                    }

                }

                Tx {
                    width: parent.width
                    color: Th.dim
                    font.pixelSize: 12
                    text: "Pin an app: open it, right-click its icon and choose Pin to Task Manager. Drag icons to reorder them. Edit mode lets you add, move or remove anything on the bar and desktop."
                }

                Btn {
                    text: "Open edit mode"
                    onClicked: be.editMode()
                }

            }

        }
        // ---- widgets

        Page {
            visible: w.page === "widgets"
            anchors.fill: parent
            title: "Widgets"

            Card {
                Tx {
                    text: "Home screen"
                    font.weight: Font.Bold
                }

                Tx {
                    width: parent.width
                    color: Th.dim
                    font.pixelSize: 12
                    text: "Click one to put it on your desktop. Hold the mouse on a widget there to move, resize or remove it."
                }

                Flow {
                    width: parent.width
                    spacing: 10

                    Repeater {
                        model: be.widgets()

                        Rectangle {
                            width: 162
                            height: 58
                            radius: 6
                            color: hm.containsMouse ? Th.hover : Th.soft

                            Ic {
                                x: 11
                                anchors.verticalCenter: parent.verticalCenter
                                size: 34
                                name: ({
                                    "weather": "tern-weather",
                                    "clock": "kclock",
                                    "calendar": "tern-calendar",
                                    "system": "utilities-system-monitor",
                                    "music": "elisa",
                                    "photos": "photos",
                                    "notes": "tern-notes",
                                    "sliders": "tern-control"
                                })[modelData.id]
                            }

                            Tx {
                                x: 54
                                width: parent.width - 60
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.name
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                id: hm

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: be.addWidget(modelData.id)
                            }

                        }

                    }

                }

                Btn {
                    text: "Remove all desktop widgets"
                    onClicked: be.clearWidgets()
                }

            }

            Card {
                Tx {
                    text: "Lock screen"
                    font.weight: Font.Bold
                }

                Tx {
                    width: parent.width
                    color: Th.dim
                    font.pixelSize: 12
                    text: "Choose up to four. Everyone walking past can see these, so sticky notes are left out."
                }

                Repeater {
                    model: [["weather", "Weather", "tern-weather"], ["calendar", "Calendar", "tern-calendar"], ["system", "System rings", "utilities-system-monitor"], ["music", "Now playing", "elisa"], ["clock", "Analog clock", "kclock"], ["photos", "Photos", "photos"]]

                    Rw {
                        icon: modelData[2]
                        title: modelData[1]

                        Sw {
                            on: w.lk.widgets.indexOf(modelData[0]) >= 0
                            onToggled: {
                                var a = w.lk.widgets.slice();
                                if (v) {
                                    if (a.length >= 4) {
                                        toast.show("Four is the most that fit. Turn one off first.", false);
                                        return ;
                                    }
                                    a.push(modelData[0]);
                                } else {
                                    a.splice(a.indexOf(modelData[0]), 1);
                                }
                                w.lk = Object.assign({
                                }, w.lk, {
                                    "widgets": a
                                });
                                be.setLock(w.lk);
                            }
                        }

                    }

                }

                Rw {
                    title: "Clock style"

                    Seg {
                        options: [["bold", "Bold"], ["regular", "Regular"], ["thin", "Thin"]]
                        value: w.lk.clock
                        onPicked: {
                            w.lk = Object.assign({
                            }, w.lk, {
                                "clock": v
                            });
                            be.setLock(w.lk);
                        }
                    }

                }

                Btn {
                    text: "Show the lock screen"
                    icon: "system-lock-screen"
                    onClicked: be.previewLock()
                }

            }

            Card {
                Tx {
                    text: "Weather city"
                    font.weight: Font.Bold
                }

                Row {
                    spacing: 8

                    Fld {
                        id: cty

                        placeholderText: "Type a city"
                        onAccepted: be.findCity(text)
                    }

                    Btn {
                        text: "Search"
                        onClicked: {
                            if (cty.text) {
                                be.findCity(cty.text);
                            }
                        }
                    }

                }

                Repeater {
                    model: w.cities

                    Rw {
                        title: modelData.name
                        sub: modelData.where

                        Btn {
                            text: "Use"
                            onClicked: {
                                be.setCity(modelData.name, modelData.lat, modelData.lon);
                                w.cities = [];
                            }
                        }

                    }

                }

            }

        }
        // ---- users

        Page {
            visible: w.page === "users"
            anchors.fill: parent
            title: "Family and users"
            sub: "Everyone gets their own desktop, settings and private folders. Use the Shared folder in Files for things you all need."

            Card {
                Repeater {
                    model: w.users

                    Item {
                        width: parent.width
                        height: 60

                        Rectangle {
                            id: avt

                            width: 46
                            height: 46
                            radius: 23
                            anchors.verticalCenter: parent.verticalCenter
                            color: ["#2b7cd3", "#ca6957", "#3e775c", "#d0942c", "#c2788e", "#377f7a"][index % 6]

                            Tx {
                                anchors.centerIn: parent
                                text: modelData.full.charAt(0).toUpperCase()
                                color: "white"
                                font.pixelSize: 20
                                font.weight: Font.Bold
                            }

                        }

                        Column {
                            x: 60
                            anchors.verticalCenter: parent.verticalCenter

                            Tx {
                                text: modelData.full + (modelData.me ? " (you)" : "")
                                font.weight: Font.DemiBold
                            }

                            Tx {
                                text: modelData.admin ? "Administrator" : "Standard user"
                                font.pixelSize: 12
                                color: Th.dim
                            }

                        }

                        Btn {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Change"
                            onClicked: sheet.edit(modelData)
                        }

                    }

                }

                Btn {
                    text: "Add a person"
                    primary: true
                    onClicked: sheet.add()
                }

            }

            Card {
                Rw {
                    icon: "user-guest"
                    title: "Guest account"
                    sub: "No password. Everything a guest saves is wiped when the next guest session starts."

                    Sw {
                        on: w.uo.guest
                        enabled: w.busy === ""
                        onToggled: w.admin(["guest", v ? "on" : "off"])
                    }

                }

                Rw {
                    icon: "user-identity"
                    title: "Sign me in automatically"
                    sub: "Skips the password when the PC starts. Leave this off on a shared PC."

                    Sw {
                        on: w.uo.auto === w.uo.me
                        enabled: w.busy === ""
                        onToggled: w.admin(["autologin", v ? w.uo.me : "off"])
                    }

                }

                Rw {
                    icon: "folder-shared"
                    title: "Shared family folder"
                    sub: "Everyone except guests can open and edit files here"

                    Btn {
                        text: "Open"
                        onClicked: be.open("/home/Shared")
                    }

                }

            }

            ScreenTimeCard {
                w: win
            }

            Card {
                Tx {
                    width: parent.width
                    font.pixelSize: 13
                    text: "Administrators can install apps, change system settings and manage people. Standard users can use every app and change their own desktop, but need an administrator's password for the rest. That is the right choice for kids."
                }

            }

        }
        // ---- devices

        WifiPage {
            visible: w.page === "wifi"
            anchors.fill: parent
            w: win
        }

        BluetoothPage {
            visible: w.page === "bluetooth"
            anchors.fill: parent
            w: win
        }

        SoundPage {
            visible: w.page === "sound"
            anchors.fill: parent
            w: win
        }

        DisplayPage {
            visible: w.page === "display"
            anchors.fill: parent
            w: win
        }

        PowerPage {
            visible: w.page === "power"
            anchors.fill: parent
            w: win
        }

        InputPage {
            visible: w.page === "input"
            anchors.fill: parent
            w: win
        }

        AccessPage {
            visible: w.page === "access"
            anchors.fill: parent
            w: win
        }

        RegionPage {
            visible: w.page === "region"
            anchors.fill: parent
            w: win
        }

        UpdatesPage {
            visible: w.page === "updates"
            anchors.fill: parent
            w: win
        }

        SaverPage {
        visible: w.page === "saver"
        anchors.fill: parent
        w: win
    }

    StoragePage {
            visible: w.page === "storage"
            anchors.fill: parent
            w: win
        }

        FixPage {
            visible: w.page === "fix"
            anchors.fill: parent
            w: win
        }

        Page {
            visible: w.page === "devices"
            anchors.fill: parent
            title: "Printers and phone"

            Card {
                Rw {
                    icon: "tern-printer"
                    title: "Printers"
                    sub: "Most printers on your network show up by themselves"

                    Btn {
                        text: "Open"
                        onClicked: be.kcm("kcm_printer_manager")
                    }

                }

                Rw {
                    icon: "org.kde.skanlite"
                    title: "Scanner"

                    Btn {
                        text: "Scan"
                        onClicked: be.launch("skanlite")
                    }

                }

                Rw {
                    icon: "kdeconnect"
                    title: "Phone link"
                    sub: "Notifications, files and clipboard shared with your phone"

                    Btn {
                        text: "Open"
                        onClicked: be.kcm("kcm_kdeconnect")
                    }

                }

            }

            Card {
                Rw {
                    icon: "drive-removable-media"
                    title: "USB sticks and disks"
                    sub: "What happens when you plug one in"

                    Btn {
                        text: "Open"
                        onClicked: be.kcm("kcm_device_automounter")
                    }

                }

                Rw {
                    icon: "tern-gamepad"
                    title: "Game controllers"
                    sub: "Test buttons and sticks"

                    Btn {
                        text: "Open"
                        onClicked: be.kcm("kcm_joystick")
                    }

                }

                Rw {
                    icon: "kolourpaint"
                    title: "Drawing tablet"

                    Btn {
                        text: "Open"
                        onClicked: be.kcm("kcm_tablet")
                    }

                }

                Rw {
                    icon: "tern-power"
                    title: "Thunderbolt"
                    sub: "Docks and fast disks"

                    Btn {
                        text: "Open"
                        onClicked: be.kcm("kcm_bolt")
                    }

                }

            }

            Card {
                Rw {
                    icon: "krdc"
                    title: "Control another PC"
                    sub: "Connects to Windows (RDP) and VNC computers"

                    Btn {
                        text: "Open"
                        onClicked: be.launch("krdc")
                    }

                }

                Rw {
                    icon: "krfb"
                    title: "Let someone help you"
                    sub: "Shares this screen with a person you trust. Only works while the window is open."

                    Btn {
                        text: "Open"
                        onClicked: be.launch("krfb")
                    }

                }

            }

        }
        // ---- apps

        Page {
            visible: w.page === "apps"
            anchors.fill: parent
            title: "Apps and defaults"

            Card {
                Rw {
                    icon: "plasmadiscover"
                    title: "App store"
                    sub: "Thousands of free apps. Install or remove them here."

                    Btn {
                        text: "Open"
                        primary: true
                        onClicked: be.launch("plasma-discover")
                    }

                }

                Rw {
                    icon: "tern-run"
                    title: "App Runner"
                    sub: "Opens app files made for other systems"

                    Btn {
                        text: "Open"
                        onClicked: be.launch("tern-run")
                    }

                }

                Rw {
                    icon: "tern-toolbox"
                    title: "Toolbox"
                    sub: "Convert files, grab text from the screen, find duplicates and more"

                    Btn {
                        text: "Open"
                        onClicked: be.launch("tern-toolbox")
                    }

                }

            }

            Card {
                Rw {
                    icon: "firefox"
                    title: "Default apps"
                    sub: "Firefox opens web links unless you change it"

                    Btn {
                        text: "Change"
                        onClicked: be.kcm("kcm_componentchooser")
                    }

                }

                Rw {
                    icon: "text-plain"
                    title: "File types"
                    sub: "Which app opens which file"

                    Btn {
                        text: "Change"
                        onClicked: be.kcm("kcm_filetypes")
                    }

                }

                Rw {
                    icon: "tern-power"
                    title: "Start with the PC"
                    sub: "Apps that open when you sign in"

                    Btn {
                        text: "Change"
                        onClicked: be.kcm("kcm_autostart")
                    }

                }

                Rw {
                    icon: "tern-keyboard"
                    title: "Shortcuts"

                    Btn {
                        text: "Change"
                        onClicked: be.kcm("kcm_keys")
                    }

                }

            }

            ClaudeCard {
                w: win
            }

        }
        // ---- performance

        Page {
            visible: w.page === "perf"
            anchors.fill: parent
            title: "Performance"
            sub: "Tern checks your memory, processor and graphics when you sign in and picks the best match."

            Card {
                Repeater {
                    model: [["auto", "Automatic", "Right now this PC gets: " + ({
                        "full": "Full",
                        "balanced": "Balanced",
                        "light": "Light"
                    })[w.pf.using]], ["full", "Full", "Glass blur, rounded windows and every animation"], ["balanced", "Balanced", "Rounded windows, no blur. Good for older laptops."], ["light", "Light", "Same design with solid panels, quick animations and no file indexing. For slow PCs and under 4 GB of memory."]]

                    Rectangle {
                        width: parent.width
                        height: 62
                        radius: 6
                        color: w.pf.mode === modelData[0] ? Qt.rgba(Th.accent.r, Th.accent.g, Th.accent.b, 0.13) : om.containsMouse ? Th.soft : "transparent"

                        Rectangle {
                            x: 14
                            anchors.verticalCenter: parent.verticalCenter
                            width: 22
                            height: 22
                            radius: 11
                            color: "transparent"
                            border.width: w.pf.mode === modelData[0] ? 7 : 2
                            border.color: w.pf.mode === modelData[0] ? Th.accent : Th.dim
                        }

                        Column {
                            x: 50
                            width: parent.width - 64
                            anchors.verticalCenter: parent.verticalCenter

                            Tx {
                                text: modelData[1]
                                font.weight: Font.DemiBold
                            }

                            Tx {
                                width: parent.width
                                text: modelData[2]
                                font.pixelSize: 12
                                color: Th.dim
                            }

                        }

                        MouseArea {
                            id: om

                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: be.setPerf(modelData[0])
                        }

                    }

                }

            }

            Card {
                Rw {
                    icon: "utilities-system-monitor"
                    title: "Task manager"
                    sub: "Find what is slowing things down"

                    Btn {
                        text: "Open"
                        onClicked: be.launch("plasma-systemmonitor")
                    }

                }

                Rw {
                    icon: "filelight"
                    title: "What fills your disk"

                    Btn {
                        text: "Open"
                        onClicked: be.launch("filelight")
                    }

                }

            }

        }
        // ---- security

        Page {
            visible: w.page === "security"
            anchors.fill: parent
            title: "Security"

            Card {
                Rw {
                    icon: "tern-firewall"
                    title: "Firewall"
                    sub: "Blocks other devices from connecting to this PC"

                    Sw {
                        on: w.fw
                        onToggled: w.admin(["firewall", v ? "on" : "off"])
                    }

                }

                Rw {
                    icon: "timeshift"
                    title: "Restore points"
                    sub: "Go back to a working system if something breaks"

                    Btn {
                        text: "Open"
                        onClicked: be.launch("timeshift-launcher")
                    }

                }

                Rw {
                    icon: "keepassxc"
                    title: "Passwords"
                    sub: "Keep your passwords in one locked file"

                    Btn {
                        text: "Open"
                        onClicked: be.launch("keepassxc")
                    }

                }

                Rw {
                    icon: "system-lock-screen"
                    title: "Screen locking"
                    sub: "When the PC locks by itself"

                    Btn {
                        text: "Change"
                        onClicked: be.kcm("kcm_screenlocker")
                    }

                }

                Rw {
                    icon: "tern-users"
                    title: "Fingerprint sign-in"
                    sub: "If this PC has a reader"

                    Btn {
                        text: "Set up"
                        onClicked: be.kcm("kcm_users")
                    }

                }

            }

        }
        // ---- about

        Page {
            visible: w.page === "about"
            anchors.fill: parent

            Column {
                width: parent.width
                spacing: 4

                Ic {
                    name: "tern-logo"
                    size: 110
                    anchors.horizontalCenter: parent.horizontalCenter
                }

                Tx {
                    text: "Tern OS"
                    font.pixelSize: 30
                    font.weight: Font.Bold
                    anchors.horizontalCenter: parent.horizontalCenter
                }

                Tx {
                    text: w.info ? w.info.os : ""
                    color: Th.dim
                    anchors.horizontalCenter: parent.horizontalCenter
                }

            }

            Card {
                spacing: 9

                Repeater {
                    model: w.info ? [["Name", w.info.host], ["Processor", w.info.cpu], ["Graphics", w.info.gpu], ["Memory", w.info.ram.toFixed(1) + " GB"], ["Storage", w.info.disk.toFixed(0) + " GB"], ["Linux kernel", w.info.kernel], ["Compatibility layer", w.info.wine], ["Firefox", w.info.firefox], ["Running for", w.info.up]] : []

                    Item {
                        width: parent.width
                        height: av.height

                        Tx {
                            text: modelData[0]
                            color: Th.dim
                            font.pixelSize: 13
                        }

                        Tx {
                            id: av

                            x: 170
                            width: parent.width - 170
                            text: modelData[1]
                            font.pixelSize: 13
                            font.weight: Font.Medium
                        }

                    }

                }

            }

            Card {
                Rw {
                    title: "Name of this PC"

                    Fld {
                        id: hn

                        width: 190
                        placeholderText: w.info ? w.info.host : ""
                    }

                    Btn {
                        text: "Save"
                        enabled: hn.text.length > 0
                        onClicked: w.admin(["hostname", hn.text])
                    }

                }

                Tx {
                    width: parent.width
                    color: Th.dim
                    font.pixelSize: 12
                    text: "An independent project built from open-source software. Licences are in /usr/share/doc."
                }

            }

        }

    }
    // ---- user sheet

    Rectangle {
        id: sheet

        property var u: null
        property bool adm: false
        property bool sure: false

        function add() {
            u = null;
            adm = false;
            sure = false;
            f1.text = f2.text = f3.text = f4.text = "";
            visible = true;
            f1.forceActiveFocus();
        }

        function edit(x) {
            u = x;
            adm = x.admin;
            sure = false;
            f1.text = x.full;
            f2.text = x.name;
            f3.text = f4.text = "";
            visible = true;
        }

        visible: false
        anchors.fill: parent
        color: "#80000000"

        MouseArea {
            anchors.fill: parent
            onClicked: sheet.visible = false
        }

        Rectangle {
            anchors.centerIn: parent
            width: 440
            height: shc.height + 48
            radius: 22
            color: Th.bg

            MouseArea {
                anchors.fill: parent
            }

            Column {
                id: shc

                x: 24
                y: 24
                width: parent.width - 48
                spacing: 12

                Tx {
                    text: sheet.u ? sheet.u.full : "Add a person"
                    font.pixelSize: 21
                    font.weight: Font.Bold
                }

                Fld {
                    id: f1

                    width: parent.width
                    placeholderText: "Name"
                    onTextEdited: {
                        if (!sheet.u) {
                            f2.text = text.toLowerCase().normalize("NFD").replace(/[^a-z0-9]/g, "").slice(0, 20);
                        }
                    }
                }

                Fld {
                    id: f2

                    width: parent.width
                    placeholderText: "User name (for signing in)"
                    enabled: !sheet.u
                    opacity: enabled ? 1 : 0.55
                }

                Fld {
                    id: f3

                    width: parent.width
                    placeholderText: sheet.u ? "New password (leave empty to keep it)" : "Password"
                    echoMode: TextInput.Password
                }

                Fld {
                    id: f4

                    width: parent.width
                    visible: f3.text.length > 0
                    placeholderText: "Password again"
                    echoMode: TextInput.Password
                }

                Seg {
                    options: [["s", "Standard"], ["a", "Administrator"]]
                    value: sheet.adm ? "a" : "s"
                    onPicked: sheet.adm = v === "a"
                }

                Tx {
                    visible: f3.text.length > 0 && f4.text.length > 0 && f3.text !== f4.text
                    text: "The passwords are different."
                    color: Th.bad
                    font.pixelSize: 12
                }

                Row {
                    spacing: 8

                    Btn {
                        primary: true
                        text: sheet.u ? "Save" : "Create"
                        busy: w.busy !== ""
                        enabled: f1.text && f2.text && (sheet.u || f3.text) && f3.text === f4.text
                        onClicked: {
                            if (!sheet.u)
                                w.admin(["user-add", f2.text, f1.text, sheet.adm ? "admin" : "standard"], f3.text);
                            else if (f3.text)
                                w.admin(["user-pass", sheet.u.name], f3.text);
                            else if (sheet.adm !== sheet.u.admin)
                                w.admin(["user-type", sheet.u.name, sheet.adm ? "admin" : "standard"]);
                            else if (f1.text !== sheet.u.full)
                                w.admin(["user-name", sheet.u.name, f1.text]);
                            else
                                sheet.visible = false;
                        }
                    }

                    Btn {
                        text: "Cancel"
                        onClicked: sheet.visible = false
                    }

                    Btn {
                        visible: !!sheet.u && !sheet.u.me
                        danger: true
                        text: sheet.sure ? "Really delete, with all files" : "Delete"
                        onClicked: sheet.sure ? w.admin(["user-del", sheet.u.name, "remove"]) : sheet.sure = true
                    }

                }

            }

        }

    }

    FileDialog {
        id: pic

        title: "Choose a picture"
        nameFilters: ["Pictures (*.jpg *.jpeg *.png *.webp)"]
        onAccepted: {
            var p = be.local(String(fileUrl));
            tgt.value === "desk" ? be.setWall(p) : be.setLockWall(p);
        }
    }

    Toast {
        id: toast
    }

}
