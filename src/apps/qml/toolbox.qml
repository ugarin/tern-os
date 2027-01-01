import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Dialogs 1.3
import Tern 1.0

Win {
    id: w

    property string page: be.first || "convert"
    property var files: []
    property string busy: ""
    property string text_: ""
    property string dir: ""
    property var dup: null
    property string col: ""
    property bool awake: false
    property string qrImg: ""
    readonly property var nav: [["convert", "Convert files", "tern-updates"], ["ocr", "Copy text from screen", "spectacle"], ["qr", "QR codes", "tern-widgets"], ["dupes", "Find duplicates", "kfind"], ["color", "Pick a colour", "kolourpaint"], ["awake", "Keep awake", "tern-power"], ["more", "More tools", "tern-toolbox"]]

    function human(n) {
        return n > 1e+09 ? (n / 1e+09).toFixed(1) + " GB" : n > 1e+06 ? (n / 1e+06).toFixed(1) + " MB" : Math.ceil(n / 1000) + " KB";
    }

    title: "Toolbox"
    width: 900
    height: 640
    minimumWidth: 760
    minimumHeight: 540
    onClosing: be.keepAwake(false)

    Connections {
        function onDone(tag, r) {
            w.busy = "";
            if (tag === "text" || tag === "color")
                w.show();

            if (r.msg)
                toast.show(r.msg, r.ok);

            if (tag === "convert") {
                w.dir = r.dir || "";
                if (r.ok)
                    w.files = [];

            }
            if (tag === "text" && r.ok)
                w.text_ = r.text;

            if (tag === "dupes")
                w.dup = r;

            if (tag === "color" && r.ok)
                w.col = r.color;

            if (tag === "trashed" && r.ok) {
                var g = [];
                w.dup.groups.forEach(function(x) {
                    var f = x.files.filter(function(p) {
                        return p !== r.path;
                    });
                    if (f.length > 1)
                        g.push({
                        "size": x.size,
                        "files": f
                    });

                });
                w.dup = {
                    "groups": g,
                    "waste": g.reduce(function(a, x) {
                        return a + x.size * (x.files.length - 1);
                    }, 0)
                };
            }
        }

        target: be
    }

    Rectangle {
        id: side

        width: 232
        height: parent.height
        color: Th.side

        Column {
            x: 12
            y: 16
            width: parent.width - 24
            spacing: 2

            Repeater {
                model: w.nav

                Rectangle {
                    readonly property bool on: w.page === modelData[0]

                    width: parent.width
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
                        onClicked: w.page = modelData[0]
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
            visible: w.page === "convert"
            anchors.fill: parent
            title: "Convert files"
            sub: "Everything happens on this PC. Nothing is uploaded."

            Drop {
                width: parent.width
                icon: "tern-updates"
                multiple: true
                label: w.files.length ? w.files.length + (w.files.length === 1 ? " file ready" : " files ready") : "Drop pictures, videos, music or documents"
                sub: w.files.length ? w.files.map(function(f) {
                    return f.split("/").pop();
                }).slice(0, 3).join(", ") : "or click to choose"
                onFiles: {
                    w.files = list;
                    w.dir = "";
                }
            }

            Card {
                visible: w.files.length > 0

                Tx {
                    text: "Turn into"
                    font.weight: Font.Bold
                }

                Flow {
                    width: parent.width
                    spacing: 8

                    Repeater {
                        id: tg

                        model: w.files.length ? be.targets(w.files[0]) : []

                        Btn {
                            text: modelData.toUpperCase()
                            busy: w.busy === modelData
                            enabled: w.busy === "" || busy
                            onClicked: {
                                w.busy = modelData;
                                be.convert(w.files, modelData);
                            }
                        }

                    }

                }

                Tx {
                    visible: tg.count === 0
                    text: "Tern can't convert this kind of file."
                    color: Th.dim
                }

            }

            Btn {
                visible: w.dir !== ""
                text: "Show in Files"
                onClicked: be.open(w.dir)
            }

        }

        Page {
            visible: w.page === "ocr"
            anchors.fill: parent
            title: "Copy text from screen"
            sub: "Drag a box around any text, even inside a picture or video. It lands on your clipboard."

            Btn {
                text: "Select an area"
                primary: true
                busy: w.busy === "ocr"
                onClicked: {
                    w.busy = "ocr";
                    w.hide();
                    be.ocr();
                }
            }

            Card {
                visible: w.text_ !== ""

                TextEdit {
                    width: parent.width
                    text: w.text_
                    color: Th.ink
                    wrapMode: TextEdit.Wrap
                    font.family: "DejaVu Sans Condensed"
                    font.pixelSize: 13
                    selectByMouse: true
                }

                Btn {
                    text: "Copy"
                    onClicked: {
                        be.copy(w.text_);
                        toast.show("Copied");
                    }
                }

            }

        }

        Page {
            visible: w.page === "qr"
            anchors.fill: parent
            title: "QR codes"

            Card {
                Tx {
                    text: "Make one"
                    font.weight: Font.Bold
                }

                Fld {
                    id: qf

                    width: parent.width
                    placeholderText: "A link, Wi-Fi password or any text"
                    onTextChanged: qt.restart()
                }

                Timer {
                    id: qt

                    interval: 350
                    onTriggered: w.qrImg = be.qr(qf.text)
                }

                Image {
                    visible: w.qrImg !== ""
                    source: w.qrImg
                    width: 220
                    height: 220
                    smooth: false
                    fillMode: Image.PreserveAspectFit
                    anchors.horizontalCenter: parent.horizontalCenter
                }

                Btn {
                    visible: w.qrImg !== ""
                    text: "Save picture"
                    onClicked: be.saveQr(w.qrImg)
                }

            }

            Card {
                Tx {
                    text: "Read one on your screen"
                    font.weight: Font.Bold
                }

                Btn {
                    text: "Select the code"
                    onClicked: {
                        w.busy = "ocr";
                        w.hide();
                        be.scanQr();
                    }
                }

                Tx {
                    visible: w.text_ !== ""
                    width: parent.width
                    text: w.text_
                }

            }

        }

        Page {
            visible: w.page === "dupes"
            anchors.fill: parent
            title: "Find duplicates"
            sub: "Finds files that are exactly the same, even if the names differ."

            Btn {
                text: "Choose a folder"
                primary: true
                busy: w.busy === "dupes"
                onClicked: fd.open()
            }

            Tx {
                visible: !!w.dup
                font.weight: Font.DemiBold
                text: !w.dup ? "" : w.dup.groups.length ? w.dup.groups.length + " sets found. You could free " + w.human(w.dup.waste) + "." : "No duplicates here."
            }

            Repeater {
                model: w.dup ? w.dup.groups.slice(0, 60) : []

                Card {
                    spacing: 4

                    Tx {
                        text: w.human(modelData.size) + " each"
                        color: Th.dim
                        font.pixelSize: 12
                    }

                    Repeater {
                        model: modelData.files

                        Rw {
                            title: modelData.split("/").pop()
                            sub: modelData

                            Tx {
                                visible: index === 0
                                text: "Original"
                                color: Th.good
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Btn {
                                visible: index > 0
                                text: "Move to Trash"
                                onClicked: be.trash(modelData)
                            }

                        }

                    }

                }

            }

        }

        Page {
            visible: w.page === "color"
            anchors.fill: parent
            title: "Pick a colour"
            sub: "Click anywhere on screen to copy that colour."

            Btn {
                text: "Pick from screen"
                primary: true
                onClicked: {
                    w.busy = "ocr";
                    w.hide();
                    be.pick();
                }
            }

            Card {
                visible: w.col !== ""

                Row {
                    spacing: 16

                    Rectangle {
                        width: 90
                        height: 90
                        radius: 6
                        color: w.col || "white"
                        border.width: 1
                        border.color: Th.line
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4

                        Tx {
                            text: w.col
                            font.pixelSize: 24
                            font.weight: Font.Bold
                        }

                        Tx {
                            readonly property color c: w.col || "white"

                            text: "rgb(" + Math.round(c.r * 255) + ", " + Math.round(c.g * 255) + ", " + Math.round(c.b * 255) + ")"
                            color: Th.dim
                        }

                    }

                }

            }

        }

        Page {
            visible: w.page === "awake"
            anchors.fill: parent
            title: "Keep awake"

            Card {
                Rw {
                    icon: "tern-power"
                    title: "Stop the PC from sleeping"
                    sub: "For long downloads or watching something. Turns off when you close Toolbox."

                    Sw {
                        on: w.awake
                        onToggled: {
                            w.awake = v;
                            be.keepAwake(v);
                        }
                    }

                }

            }

        }

        Page {
            visible: w.page === "more"
            anchors.fill: parent
            title: "More tools"

            Card {
                Repeater {
                    model: [["simplescreenrecorder", "Record the screen", "Video with sound", "simplescreenrecorder"], ["kdeconnect", "Link your phone", "Share files, clipboard and notifications", "kdeconnect-app"], ["keepassxc", "Password safe", "One locked file for every password", "keepassxc"], ["filelight", "Disk map", "See what takes up space", "filelight"], ["timeshift", "Restore points", "Undo a bad update", "timeshift-launcher"], ["partitionmanager", "Disks and USB sticks", "Format, resize and check", "partitionmanager"], ["skanlite", "Scan a page", "Works with most scanners", "skanlite"], ["qbittorrent", "Torrents", "Download shared files", "qbittorrent"]]

                    Rw {
                        icon: modelData[0]
                        title: modelData[1]
                        sub: modelData[2]

                        Btn {
                            text: "Open"
                            onClicked: be.launch(modelData[3])
                        }

                    }

                }

            }

        }

    }

    FileDialog {
        id: fd

        selectFolder: true
        title: "Choose a folder"
        onAccepted: {
            w.busy = "dupes";
            w.dup = null;
            be.dupes(be.local(String(fileUrl)));
        }
    }

    Toast {
        id: toast
    }

}
