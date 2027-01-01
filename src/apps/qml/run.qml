import QtQuick 2.15
import QtQuick.Controls 2.15
import Tern 1.0

Win {
    id: w

    property var info: null
    property string busy: ""
    property var found: []
    property string extraBusy: ""
    property string link: ""
    readonly property var labels: ({
        "run": "Run",
        "unpack": "Unpack and look inside",
        "mac": "Run",
        "macpkg": "Install",
        "macsetup": "Set up Mac support",
        "ios": "Install on my iPhone or iPad",
        "android": "Install on my phone",
        "deb": "Install",
        "rpm": "Convert and install",
        "appimage": "Run",
        "flatpak": "Install",
        "jar": "Run",
        "script": "Run in Terminal",
        "elf": "Run in Terminal"
    })

    function look(p) {
        info = null;
        found = [];
        link = "";
        busy = "Reading the file";
        be.inspect(p);
    }

    title: "App Runner"
    width: 760
    height: 640
    minimumWidth: 640
    minimumHeight: 560
    Component.onCompleted: {
        if (be.first) {
            look(be.first);
        }
    }

    Connections {
        function onProgress(t) {
            w.busy = t;
        }

        function onDone(tag, r) {
            if (tag === "info") {
                w.busy = "";
                if (r.ok === false)
                    toast.show(r.msg, false);
                else
                    w.info = r;
            } else if (tag === "act") {
                w.busy = "";
                if (r.found) {
                    w.found = r.found;
                } else {
                    toast.show(r.msg, r.ok);
                    w.link = r.link || "";
                    if (r.again)
                        w.look(w.info.path);

                }
            } else if (tag.indexOf("extra:") === 0) {
                w.extraBusy = "";
                toast.show(r.msg, r.ok);
            }
        }

        target: be
    }

    Page {
        visible: !w.info && !w.busy
        anchors.fill: parent
        title: "Open any app"
        sub: "Drop in an app file. You'll see what it is and what will work before anything runs."

        Drop {
            width: parent.width
            label: "Drop an app file here"
            sub: ".exe  .msi  .app  .dmg  .pkg  .ipa  .apk  .deb  .rpm  .AppImage  .flatpakref  .jar  .sh"
            onFiles: w.look(list[0])
        }

        Card {
            visible: wl.count > 0

            Tx {
                text: "Your Windows apps"
                font.weight: Font.Bold
            }

            Flow {
                width: parent.width
                spacing: 6

                Repeater {
                    id: wl

                    model: be.winApps()

                    Rectangle {
                        width: 104
                        height: 96
                        radius: 14
                        color: wm.containsMouse ? Th.soft : "transparent"

                        Ic {
                            name: modelData.icon
                            size: 44
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 10
                        }

                        Tx {
                            width: parent.width - 8
                            x: 4
                            y: 60
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData.name
                            font.pixelSize: 11
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }

                        MouseArea {
                            id: wm

                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: be.startDesktop(modelData.file)
                        }

                    }

                }

            }

        }

        Card {
            Tx {
                text: "Windows extras"
                font.weight: Font.Bold
            }

            Tx {
                width: parent.width
                text: "Some Windows apps expect extra parts. Add them once and every app can use them."
                color: Th.dim
                font.pixelSize: 12
            }

            Flow {
                width: parent.width
                spacing: 8

                Repeater {
                    model: [["vcrun2022", "Visual C++"], ["dotnet48", ".NET 4.8"], ["d3dx9 d3dcompiler_47", "DirectX 9"], ["dxvk", "Faster 3D (DXVK)"], ["corefonts", "Windows fonts"]]

                    Btn {
                        text: modelData[1]
                        busy: w.extraBusy === modelData[0]
                        enabled: !w.extraBusy || busy
                        onClicked: {
                            w.extraBusy = modelData[0];
                            be.extra(modelData[0]);
                        }
                    }

                }

            }

            Row {
                spacing: 8

                Btn {
                    text: "Windows settings"
                    onClicked: be.extra("winecfg")
                }

                Btn {
                    text: "Remove Windows apps"
                    onClicked: be.extra("uninstaller")
                }

            }

        }

    }

    Column {
        visible: w.busy !== ""
        anchors.centerIn: parent
        spacing: 18

        Spin {
            size: 44
            anchors.horizontalCenter: parent.horizontalCenter
        }

        Tx {
            text: w.busy
            font.pixelSize: 15
            font.weight: Font.DemiBold
            anchors.horizontalCenter: parent.horizontalCenter
        }

    }

    Page {
        visible: !!w.info && !w.busy
        anchors.fill: parent

        Row {
            spacing: 18
            width: parent.width

            Ic {
                id: big

                name: w.info ? w.info.icon : ""
                size: 84
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 102
                spacing: 4

                Tx {
                    width: parent.width
                    text: w.info ? w.info.title : ""
                    font.pixelSize: 25
                    font.weight: Font.Bold
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }

                Tx {
                    width: parent.width
                    text: w.info ? w.info.path : ""
                    color: Th.dim
                    font.pixelSize: 12
                    elide: Text.ElideMiddle
                    wrapMode: Text.NoWrap
                }

            }

        }

        Rectangle {
            readonly property color c: !w.info ? Th.dim : w.info.level === "bad" ? Th.bad : w.info.level === "warn" ? Th.warn : Th.good

            width: parent.width
            height: st.height + 28
            radius: 14
            color: Qt.rgba(c.r, c.g, c.b, 0.13)

            Rectangle {
                x: 16
                y: 20
                width: 10
                height: 10
                radius: 5
                color: parent.c
            }

            Tx {
                id: st

                x: 38
                y: 14
                width: parent.width - 54
                text: w.info ? w.info.status : ""
                font.pixelSize: 13
                lineHeight: 1.25
            }

        }

        Card {
            spacing: 8

            Repeater {
                model: w.info ? w.info.facts : []

                Item {
                    width: parent.width
                    height: Math.max(20, fv.height)

                    Tx {
                        text: modelData[0]
                        color: Th.dim
                        font.pixelSize: 13
                        width: 130
                    }

                    Tx {
                        id: fv

                        x: 140
                        width: parent.width - 140
                        text: modelData[1]
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }

                }

            }

        }

        Card {
            visible: !!w.info && w.info.extra.indexOf("window") >= 0

            Rw {
                title: "Run in a window"
                sub: "Helps older games that change the screen size"

                Sw {
                    id: win

                    on: false
                    onToggled: on = v
                }

            }

            Rw {
                title: "Run in its own space"
                sub: "Keeps this app apart from your other Windows apps"

                Sw {
                    id: spc

                    on: false
                    onToggled: on = v
                }

            }

        }

        Card {
            visible: w.found.length > 0

            Tx {
                text: "Found inside"
                font.weight: Font.Bold
            }

            Repeater {
                model: w.found

                Rw {
                    icon: "application-x-tern-macapp"
                    title: modelData.split("/").pop()

                    Btn {
                        text: "Open"
                        primary: true
                        onClicked: w.look(modelData)
                    }

                }

            }

        }

        Row {
            spacing: 10

            Btn {
                visible: !!w.info && w.info.action !== "" && w.info.level !== "bad"
                primary: true
                text: w.info ? (w.labels[w.info.action] || "Open") : ""
                onClicked: {
                    w.busy = "Working";
                    be.act(w.info.path, w.info.action, win.on, spc.on);
                }
            }

            Btn {
                visible: !!w.info && w.info.extra.indexOf("addmenu") >= 0
                text: "Add to Start menu"
                onClicked: {
                    w.busy = "Adding";
                    be.act(w.info.path, "addmenu", false, false);
                }
            }

            Btn {
                visible: !!w.info && w.info.action === "ios"
                text: "Unpack"
                onClicked: {
                    w.busy = "Unpacking";
                    be.act(w.info.path, "unpackipa", false, false);
                }
            }

            Btn {
                visible: w.link !== ""
                text: "Open website"
                onClicked: be.open(w.link)
            }

            Btn {
                text: "Choose another file"
                onClicked: {
                    w.info = null;
                    w.found = [];
                }
            }

        }

    }

    Toast {
        id: toast
    }

}
