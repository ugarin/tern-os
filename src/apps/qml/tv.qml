import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Dialogs 1.3
import Tern 1.0

Win {
    id: w

    property string tab: "home"
    property var tun: be.tuners()
    property var drv: be.drives()
    property var ch: be.channels()
    property var ls: be.lists()
    property var toons: []
    property int pg: 1
    property string busy: ""
    property var vids: []
    property string vt: ""
    property string filt: ""
    property string reg: ""

    title: "TV"
    width: 1060
    height: 720
    minimumWidth: 860
    minimumHeight: 560
    onTabChanged: {
        if (tab === "toons" && !toons.length) {
            busy = "toons";
            be.cartoons("", 1);
        }
    }

    Timer {
        interval: 2500
        running: true
        repeat: true
        onTriggered: {
            var a = JSON.stringify(w.tun), t = be.tuners(), d = be.drives();
            if (JSON.stringify(t) !== a) {
                w.tun = t;
                if (t.length) {
                    toast.show(t[0].name + " connected");
                    w.tab = "tuner";
                }
            }
            if (JSON.stringify(d) !== JSON.stringify(w.drv))
                w.drv = d;

        }
    }

    Connections {
        function onDone(t, r) {
            w.busy = "";
            if (r.msg)
                toast.show(r.msg.indexOf("urlopen") >= 0 || r.msg.indexOf("HTTP") >= 0 ? "Can't reach the video library. Check your internet connection." : r.msg, r.ok);

            if (t === "scan")
                w.ch = be.channels();

            if (t === "list")
                w.ls = be.lists();

            if (t === "files") {
                w.vids = r.r;
                if (!r.r.length)
                    toast.show("No videos or channel lists on this drive.", false);

            }
            if (t === "toons" && r.ok) {
                w.toons = r.page > 1 ? w.toons.concat(r.r) : r.r;
                w.pg = r.page;
            }
        }

        target: be
    }

    Rectangle {
        id: side

        width: 226
        height: parent.height
        color: Th.side

        Column {
            x: 12
            y: 16
            width: 202
            spacing: 2

            Repeater {
                model: [["home", "Watch", "tern-tv"], ["tuner", "TV channels", "tern-network"], ["usb", "USB drive", "drive-removable-media"], ["toons", "Free cartoons", "tern-gamepad"], ["lists", "My channel lists", "ksystemlog"]]

                Rectangle {
                    readonly property bool on: w.tab === modelData[0]

                    width: 202
                    height: 42
                    radius: 11
                    color: on ? Th.accent : nm.containsMouse ? Th.soft : "transparent"

                    Ic {
                        x: 9
                        name: modelData[2]
                        size: 26
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Tx {
                        x: 46
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData[1]
                        color: parent.on ? "white" : Th.ink
                        font.pixelSize: 13
                        font.weight: parent.on ? Font.DemiBold : Font.Medium
                    }

                    MouseArea {
                        id: nm

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: w.tab = modelData[0]
                    }

                }

            }

        }

    }

    Item {
        anchors.left: side.right
        anchors.right: parent.right
        height: parent.height

        Page {
            visible: w.tab === "home"
            anchors.fill: parent
            title: "What do you want to watch?"

            Flow {
                width: parent.width
                spacing: 14

                Repeater {
                    model: [["tuner", "TV channels", w.ch.length ? w.ch.length + " channels ready" : w.tun.length ? "Tuner found. Scan for channels." : "Plug in a USB TV stick and aerial", "#69acd0", "#4194be"], ["toons", "Free cartoons", "Classic public-domain cartoons", "#de7a68", "#cb5e4b"], ["usb", "USB drive", w.drv.length ? w.drv[0].name + " is plugged in" : "Plug in a drive with videos", "#56a09b", "#2e6b67"], ["lists", "My channel lists", w.ls.length ? w.ls.length + " added" : "Add an M3U list from your provider", "#d69aac", "#a85a71"]]

                    Rectangle {
                        width: (parent.width - 14) / 2
                        height: 168
                        radius: 12
                        scale: hm.pressed ? 0.97 : hm.containsMouse ? 1.015 : 1


                        Tx {
                            x: 22
                            y: 94
                            text: modelData[1]
                            color: "white"
                            font.pixelSize: 22
                            font.weight: Font.Bold
                        }

                        Tx {
                            x: 22
                            y: 126
                            text: modelData[2]
                            color: "#e6ffffff"
                            font.pixelSize: 13
                        }

                        MouseArea {
                            id: hm

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: w.tab = modelData[0]
                        }

                        gradient: Gradient {
                            GradientStop {
                                position: 0
                                color: modelData[3]
                            }

                            GradientStop {
                                position: 1
                                color: modelData[4]
                            }

                        }

                        Behavior on scale {
                            NumberAnimation {
                                duration: 120
                            }

                        }

                    }

                }

            }

        }

        Page {
            visible: w.tab === "tuner"
            anchors.fill: parent
            title: "TV channels"
            sub: "Free over-the-air TV through a USB tuner stick and an aerial. Channels depend on what is broadcast where you live."

            Card {
                Tx {
                    text: w.tun.length ? w.tun[0].name : "No TV stick found"
                    font.weight: Font.Bold
                }

                Tx {
                    visible: !w.tun.length
                    width: parent.width
                    color: Th.dim
                    font.pixelSize: 13
                    text: "Plug a DVB-T2 (Europe) or ATSC (US) USB stick into this PC and connect its aerial. It appears here by itself. Some sticks need drivers that Linux does not include, so check that yours says it works with Linux."
                }

                Row {
                    visible: w.tun.length > 0
                    spacing: 10

                    ComboBox {
                        id: cb

                        width: 220
                        model: be.regions()
                        onActivated: w.reg = currentText
                        Component.onCompleted: {
                            var i = find("rs-All") >= 0 ? find("rs-All") : find("auto-Default");
                            if (i < 0)
                                i = 0;

                            currentIndex = i;
                            w.reg = currentText;
                        }
                    }

                    Btn {
                        primary: true
                        text: w.ch.length ? "Scan again" : "Scan for channels"
                        busy: w.busy === "scan"
                        onClicked: {
                            w.busy = "scan";
                            be.scan(w.tun[0].id, w.reg);
                        }
                    }

                }

                Tx {
                    visible: w.busy === "scan"
                    text: "This takes 5 to 15 minutes."
                    color: Th.dim
                    font.pixelSize: 12
                }

            }

            Card {
                visible: w.ch.length > 0
                spacing: 2

                Repeater {
                    model: w.ch

                    Row_ {
                        nm: modelData.name
                        gr: ""
                        onGo: be.play(modelData.url, modelData.name)
                    }

                }

            }

        }

        Page {
            visible: w.tab === "usb"
            anchors.fill: parent
            title: "USB drive"
            sub: "Finds every video and channel list on the drive."

            Card {
                Tx {
                    visible: !w.drv.length
                    text: "Plug in a USB drive and it shows up here."
                    color: Th.dim
                }

                Repeater {
                    model: w.drv

                    Rw {
                        icon: "drive-removable-media"
                        title: modelData.name
                        sub: modelData.path

                        Btn {
                            primary: true
                            text: "Show videos"
                            busy: w.busy === "usb"
                            onClicked: {
                                w.busy = "usb";
                                be.look(modelData.path);
                            }
                        }

                    }

                }

                Btn {
                    text: "Choose a folder instead"
                    onClicked: fo.open()
                }

            }

            Card {
                visible: w.vids.length > 0
                spacing: 2

                Repeater {
                    model: w.vids.slice(0, 300)

                    Row_ {
                        nm: modelData.name
                        gr: modelData.group
                        onGo: be.play(modelData.url, modelData.name)
                    }

                }

            }

        }

        Item {
            visible: w.tab === "toons"
            anchors.fill: parent

            Tx {
                x: 28
                y: 24
                text: "Free cartoons"
                font.pixelSize: 27
                font.weight: Font.Bold
            }

            Tx {
                x: 28
                y: 60
                text: "Public-domain classics. Legal to watch, no account needed."
                color: Th.dim
                font.pixelSize: 13
            }

            Fld {
                anchors.right: parent.right
                anchors.rightMargin: 28
                y: 24
                placeholderText: "Search cartoons"
                onAccepted: {
                    w.busy = "toons";
                    be.cartoons(text, 1);
                    w.filt = text;
                }
            }

            GridView {
                id: gv

                anchors.fill: parent
                anchors.topMargin: 94
                anchors.leftMargin: 22
                anchors.rightMargin: 10
                clip: true
                cellWidth: Math.floor(width / Math.floor(width / 196))
                cellHeight: 186
                model: w.toons
                onAtYEndChanged: {
                    if (atYEnd && count >= 36 * w.pg && !w.busy) {
                        w.busy = "toons";
                        be.cartoons(w.filt, w.pg + 1);
                    }
                }

                ScrollBar.vertical: ScrollBar {
                }

                delegate: Item {
                    width: gv.cellWidth
                    height: 186

                    Rectangle {
                        x: 6
                        width: parent.width - 12
                        height: 126
                        radius: 14
                        clip: true
                        color: Th.soft

                        Image {
                            anchors.fill: parent
                            source: modelData.thumb
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 46
                            height: 46
                            radius: 23
                            color: "#cc000000"
                            visible: tm.containsMouse

                            Tx {
                                anchors.centerIn: parent
                                anchors.horizontalCenterOffset: 2
                                text: "▶"
                                color: "white"
                                font.pixelSize: 18
                            }

                        }

                    }

                    Tx {
                        x: 8
                        y: 132
                        width: parent.width - 16
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        text: modelData.name
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: tm

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            toast.show("Opening " + modelData.name);
                            be.playArchive(modelData.id, modelData.name);
                        }
                    }

                }

            }

            Spin {
                visible: w.busy === "toons"
                anchors.centerIn: parent
                size: 40
            }

        }

        Page {
            visible: w.tab === "lists"
            anchors.fill: parent
            title: "My channel lists"
            sub: "Many TV and internet providers give customers an M3U list. Paste its link or open the file. Only add lists you have the right to watch."

            Card {
                Row {
                    spacing: 8

                    Fld {
                        id: lu

                        width: 380
                        placeholderText: "https://…/list.m3u"
                    }

                    Btn {
                        primary: true
                        text: "Add"
                        busy: w.busy === "list"
                        enabled: lu.text.length > 4
                        onClicked: {
                            w.busy = "list";
                            be.addList(lu.text);
                        }
                    }

                    Btn {
                        text: "Open file"
                        onClicked: ff.open()
                    }

                }

            }

            Repeater {
                model: w.ls

                Card {
                    id: lc

                    property var li: modelData
                    property string q: ""

                    spacing: 2

                    Rw {
                        title: modelData.name
                        sub: modelData.ch.length + " channels"

                        Fld {
                            width: 170
                            placeholderText: "Search"
                            onTextChanged: lc.q = text.toLowerCase()
                        }

                        Btn {
                            text: "Remove"
                            danger: true
                            onClicked: {
                                be.dropList(modelData.from);
                                w.ls = be.lists();
                            }
                        }

                    }

                    Repeater {
                        model: lc.li.ch.filter(function(c) {
                            return c.name.toLowerCase().indexOf(lc.q) >= 0;
                        }).slice(0, 80)

                        Row_ {
                            nm: modelData.name
                            gr: modelData.group
                            onGo: be.play(modelData.url, modelData.name)
                        }

                    }

                }

            }

        }

    }

    FileDialog {
        id: ff

        nameFilters: ["Channel lists (*.m3u *.m3u8)"]
        onAccepted: {
            w.busy = "list";
            be.addList(String(fileUrl));
        }
    }

    FileDialog {
        id: fo

        selectFolder: true
        onAccepted: {
            w.busy = "usb";
            be.look(be.local(String(fileUrl)));
        }
    }

    Toast {
        id: toast
    }

    component Row_: Rectangle {
        property string nm
        property string gr

        signal go()

        width: parent ? parent.width : 300
        height: 52
        radius: 13
        color: rm.containsMouse ? Th.soft : "transparent"

        Rectangle {
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 36
            height: 36
            radius: 10

            Tx {
                anchors.centerIn: parent
                text: "▶"
                color: "white"
                font.pixelSize: 13
            }

            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: "#3f90ad"
                }

                GradientStop {
                    position: 1
                    color: "#54a6cf"
                }

            }

        }

        Column {
            x: 56
            width: parent.width - 70
            anchors.verticalCenter: parent.verticalCenter

            Tx {
                width: parent.width
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
                text: nm
                font.weight: Font.DemiBold
            }

            Tx {
                visible: gr !== ""
                width: parent.width
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
                text: gr
                color: Th.dim
                font.pixelSize: 11
            }

        }

        MouseArea {
            id: rm

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.go()
        }

    }

}
