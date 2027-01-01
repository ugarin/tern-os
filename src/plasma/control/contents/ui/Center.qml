import QtQuick 2.15
import QtQuick.Layouts 1.15
import org.kde.plasma.core 2.0 as PlasmaCore
import org.kde.plasma.plasmoid 2.0
import org.tern.widgets 1.0

Item {
    id: c

    property Item app
    readonly property var st: app.st
    readonly property color ink: PlasmaCore.Theme.textColor
    readonly property color pane: Qt.rgba(ink.r, ink.g, ink.b, 0.08)
    readonly property color dim: Qt.rgba(ink.r, ink.g, ink.b, 0.74)
    property bool edit: false
    readonly property var items: plasmoid.configuration.items
    readonly property real s: 78
    readonly property real gap: 12
    readonly property var all: ({
        "night": ["Night light", "tern-sym-night", "toggle"],
        "awake": ["Keep awake", "tern-sym-awake", "toggle"],
        "light": ["Screen light", "tern-sym-light", "run", "tern-cc light"],
        "timer": ["Clock", "tern-sym-timer", "run", "kclock"],
        "calc": ["Calculator", "tern-sym-calc", "run", "kcalc"],
        "camera": ["Camera", "tern-sym-camera", "run", "kamoso"],
        "shot": ["Screenshot", "tern-sym-shot", "run", "tern-cc shot"],
        "record": ["Record screen", "tern-sym-record", "run", "simplescreenrecorder"],
        "text": ["Copy text", "tern-sym-text", "run", "tern-toolbox ocr"],
        "power": ["Power mode", "tern-sym-power", "cycle"],
        "lock": ["Lock", "tern-sym-lock", "run", "loginctl lock-session"],
        "phone": ["Phone link", "tern-sym-phone", "run", "kdeconnect-app"],
        "mic": ["Microphone", "tern-sym-mic", "toggle"],
        "qr": ["Scan QR", "tern-sym-qr", "run", "tern-toolbox qr"],
        "notes": ["Sticky note", "tern-sym-note", "run", "tern-cc note"],
        "maps": ["Maps", "tern-sym-maps", "run", "tern-maps"],
        "tv": ["TV", "tern-sym-tv", "run", "tern-tv"],
        "tasks": ["Task manager", "tern-sym-tasks", "run", "plasma-systemmonitor"],
        "users": ["Switch user", "tern-sym-users", "run", "tern-cc switch"],
        "cast": ["Displays", "tern-sym-cast", "run", "tern-settings display"]
    })

    signal reveal()

    function settings(page) {
        plasmoid.expanded = false;
        app.run("tern-settings " + page);
    }

    Layout.minimumWidth: 4 * s + 3 * gap + 28
    Layout.maximumWidth: Layout.minimumWidth
    Layout.preferredWidth: Layout.minimumWidth
    Layout.minimumHeight: col.height + 28
    Layout.maximumHeight: Layout.minimumHeight
    Layout.preferredHeight: Layout.minimumHeight

    Connections {
        function onExpandedChanged() {
            if (plasmoid.expanded)
                c.reveal();

        }

        target: plasmoid
    }

    Column {
        id: col

        x: 14
        y: 14
        spacing: c.gap

        Row {
            spacing: c.gap

            Rectangle {
                width: 2 * c.s + c.gap
                height: width
                radius: 32
                color: c.pane
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.2)

                Grid {
                    anchors.centerIn: parent
                    columns: 2
                    spacing: 14

                    Dot {
                        on: c.st.air
                        tint: "#e2a53c"
                        icon: "tern-sym-air"
                        label: "Airplane mode"
                        page: "wifi"
                        onClicked: mouse.button === Qt.RightButton ? c.settings(page) : app.set("air", c.st.air ? "off" : "on")
                    }

                    Dot {
                        on: c.st.hot
                        tint: "#508f72"
                        icon: "tern-sym-hot"
                        label: "Share internet (hotspot)"
                        page: "wifi"
                        onClicked: mouse.button === Qt.RightButton ? c.settings(page) : app.set("hot", c.st.hot ? "off" : "on")
                    }

                    Dot {
                        on: c.st.wifi
                        icon: "tern-sym-wifi"
                        label: c.st.ssid || "Wi-Fi"
                        page: "wifi"
                        onClicked: mouse.button === Qt.RightButton ? c.settings(page) : app.set("wifi", c.st.wifi ? "off" : "on")
                    }

                    Dot {
                        on: c.st.bt
                        icon: "tern-sym-bt"
                        label: c.st.btdev || "Bluetooth"
                        page: "bluetooth"
                        onClicked: mouse.button === Qt.RightButton ? c.settings(page) : app.set("bt", c.st.bt ? "off" : "on")
                    }

                }

            }

            MusicTile {
                width: 2 * c.s + c.gap
                height: width
                flat: true
                c1: c.pane
                c2: c.pane
            }

        }

        Row {
            spacing: c.gap

            Column {
                spacing: c.gap

                Round {
                    wide: true
                    on: c.st.dnd
                    tint: "#5da0c4"
                    icon: "tern-sym-focus"
                    label: "Focus"
                    sub: c.st.dnd ? "Notifications are quiet" : "Off"
                    onClicked: app.set("dnd", c.st.dnd ? "off" : "on")
                }

                Round {
                    wide: true
                    on: c.st.dark
                    tint: "#415054"
                    icon: "tern-sym-dark"
                    label: "Dark mode"
                    sub: c.st.dark ? "On" : "Off"
                    onClicked: app.set("dark", c.st.dark ? "off" : "on")
                }

            }

            Tall {
                icon: "tern-sym-bright"
                ok: c.st.bri >= 0
                v: Math.max(0, c.st.bri)
                onMoved: app.run("tern-cc set bri " + v)
            }

            Tall {
                icon: c.st.mute || shown === 0 ? "tern-sym-mute" : "tern-sym-vol"
                v: c.st.mute ? 0 : c.st.vol
                onMoved: app.run("tern-cc set vol " + v)
            }

        }

        Grid {
            columns: 4
            spacing: c.gap

            Repeater {
                model: c.edit ? Object.keys(c.all) : c.items

                Round {
                    readonly property var it: c.all[modelData] || ["", "", "run", ""]

                    label: modelData === "power" ? ({
                        "performance": "Fast",
                        "power-saver": "Saver"
                    })[c.st.power] || "Balanced" : it[0]
                    icon: it[1]
                    tint: modelData === "night" ? "#e2a43a" : modelData === "awake" ? "#508f72" : modelData === "mic" ? "#c45b48" : "#4ca2cd"
                    on: c.edit ? c.items.indexOf(modelData) >= 0 : it[2] === "toggle" ? !!c.st[modelData] : modelData === "power" && c.st.power === "performance"
                    onClicked: {
                        if (c.edit) {
                            var a = Array.from(c.items), i = a.indexOf(modelData);
                            if (i >= 0)
                                a.splice(i, 1);
                            else
                                a.push(modelData);
                            plasmoid.configuration.items = a;
                            return ;
                        }
                        if (it[2] === "toggle") {
                            app.set(modelData, c.st[modelData] ? "off" : "on");
                        } else if (it[2] === "cycle") {
                            app.set("power", c.st.power === "balanced" ? "performance" : c.st.power === "performance" ? "power-saver" : "balanced");
                        } else {
                            plasmoid.expanded = false;
                            app.run(it[3]);
                        }
                    }
                }

            }

        }

        Item {
            width: 4 * c.s + 3 * c.gap
            height: 26

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: c.edit ? "Click to add or remove" : (c.st.bat >= 0 ? c.st.bat + "%" + (c.st.chg ? ", charging" : "") + "  ·  " : "") + (c.st.ssid || c.st.net || "Choose a Wi-Fi network")
                color: c.dim
                font.pixelSize: 12
                font.weight: Font.Medium

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    enabled: !c.edit
                    cursorShape: Qt.PointingHandCursor
                    onClicked: c.settings("wifi")
                }

            }

            MouseArea {
                anchors.right: parent.right
                width: et.width + 24
                height: 26
                onClicked: c.edit = !c.edit

                Rectangle {
                    anchors.fill: parent
                    radius: 13
                    color: c.pane
                }

                Text {
                    id: et

                    anchors.centerIn: parent
                    text: c.edit ? "Done" : "Edit"
                    color: c.ink
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }

            }

        }

    }

    component Round: MouseArea {
        id: rd

        property bool on: false
        property string icon
        property string label
        property string sub
        property color tint: "#4ca2cd"
        property bool wide: false
        property real pop: 1

        width: wide ? 2 * c.s + c.gap : c.s
        height: c.s
        hoverEnabled: true
        scale: (pressed ? 0.92 : containsMouse ? 1.035 : 1) * pop

        Connections {
            function onReveal() {
                if (PlasmaCore.Units.longDuration > 130)
                    pa.restart();

            }

            target: c
        }

        SequentialAnimation {
            id: pa

            PropertyAction {
                target: rd
                property: "pop"
                value: 0.72
            }

            PauseAnimation {
                duration: 20 + Math.random() * 110
            }

            NumberAnimation {
                target: rd
                property: "pop"
                to: 1
                duration: 200
                easing.type: Easing.OutBack
            }

        }

        Rectangle {
            anchors.fill: parent
            radius: rd.wide ? 26 : 24
            color: rd.on && !rd.wide ? rd.tint : c.pane

            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: "transparent"
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.22)
            }

            Rectangle {
                x: 6
                y: 2
                width: parent.width - 12
                height: parent.height * 0.42
                radius: 20
                color: "white"
                opacity: rd.on && !rd.wide ? 0.16 : 0.06
            }

            Behavior on color {
                ColorAnimation {
                    duration: 160
                }

            }

        }

        Rectangle {
            visible: rd.wide
            x: 13
            anchors.verticalCenter: parent.verticalCenter
            width: 46
            height: 46
            radius: 23
            color: rd.on ? rd.tint : c.pane

            Behavior on color {
                ColorAnimation {
                    duration: 160
                }

            }

        }

        PlasmaCore.IconItem {
            x: rd.wide ? 24 : (parent.width - width) / 2
            y: rd.wide ? (parent.height - height) / 2 : 15
            width: rd.wide ? 24 : 28
            height: width
            source: rd.icon
            colorGroup: rd.on ? PlasmaCore.Theme.ComplementaryColorGroup : PlasmaCore.Theme.NormalColorGroup
        }

        Text {
            visible: !rd.wide
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 10
            width: parent.width - 8
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: rd.label
            color: rd.on ? "white" : c.ink
            font.pixelSize: 10
            font.weight: Font.DemiBold
        }

        Column {
            visible: rd.wide
            x: 70
            width: parent.width - 80
            anchors.verticalCenter: parent.verticalCenter

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: rd.label
                color: c.ink
                font.pixelSize: 13
                font.weight: Font.Bold
            }

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: rd.sub
                color: c.dim
                font.pixelSize: 11
            }

        }

        Behavior on scale {
            NumberAnimation {
                duration: 150
                easing.type: Easing.OutBack
            }

        }

    }

    component Dot: MouseArea {
        id: dt

        property string page
        property bool on
        property string icon
        property color tint: "#4ca2cd"
        property string label

        acceptedButtons: Qt.LeftButton | Qt.RightButton
        width: 60
        height: 60
        hoverEnabled: true
        scale: pressed ? 0.88 : containsMouse ? 1.06 : 1

        Rectangle {
            anchors.centerIn: parent
            width: 54
            height: 54
            radius: 27
            color: dt.on ? dt.tint : c.pane
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.2)

            Rectangle {
                x: 9
                y: 3
                width: 36
                height: 22
                radius: 14
                color: "white"
                opacity: dt.on ? 0.2 : 0.07
            }

            Behavior on color {
                ColorAnimation {
                    duration: 160
                }

            }

        }

        PlasmaCore.IconItem {
            anchors.centerIn: parent
            width: 25
            height: 25
            source: dt.icon
            colorGroup: dt.on ? PlasmaCore.Theme.ComplementaryColorGroup : PlasmaCore.Theme.NormalColorGroup
        }

        PlasmaCore.ToolTipArea {
            anchors.fill: parent
            mainText: dt.label
        }

        Behavior on scale {
            NumberAnimation {
                duration: 150
                easing.type: Easing.OutBack
            }

        }

    }

    component Tall: Item {
        id: tl

        property real v: 50
        property string icon
        property bool ok: true
        property bool drag: ma.pressed
        property real shown: drag ? shown : v

        signal moved(int v)

        width: c.s
        height: 2 * c.s + c.gap
        opacity: ok ? 1 : 0.45
        onVChanged: {
            if (!drag) {
                shown = v;
            }
        }

        Rectangle {
            id: bx

            anchors.fill: parent
            radius: 26
            color: c.pane
            clip: true
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.2)

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: Math.max(parent.height * tl.shown / 100, tl.shown > 0 ? 28 : 0)
                radius: 26

                Behavior on height {
                    NumberAnimation {
                        duration: 110
                        easing.type: Easing.OutCubic
                    }

                }

                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: "#ffffff"
                    }

                    GradientStop {
                        position: 1
                        color: "#d2e0e7"
                    }

                }

            }

        }

        PlasmaCore.IconItem {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 18
            width: 27
            height: 27
            source: tl.icon
            colorGroup: PlasmaCore.Theme.NormalColorGroup

            Rectangle {
                z: -1
            }

        }

        MouseArea {
            id: ma

            function go(y) {
                tl.shown = Math.max(0, Math.min(100, Math.round((1 - y / height) * 100)));
                th.v = tl.shown;
                if (!th.running)
                    th.start();

            }

            anchors.fill: parent
            enabled: tl.ok
            onPressed: go(mouse.y)
            onPositionChanged: {
                if (pressed) {
                    go(mouse.y);
                }
            }
            onWheel: {
                tl.shown = Math.max(0, Math.min(100, tl.shown + (wheel.angleDelta.y > 0 ? 5 : -5)));
                tl.moved(tl.shown);
            }
        }

        Timer {
            id: th

            property int v

            interval: 70
            onTriggered: tl.moved(v)
        }

    }

}
