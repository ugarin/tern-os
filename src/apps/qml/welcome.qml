import QtQuick 2.15
import Tern 1.0

Win {
    id: w

    property int step: 0
    property string layout: "dock"
    property bool busy: false

    title: "Welcome to Tern"
    width: 780
    height: 560
    minimumWidth: 780
    maximumWidth: 780
    minimumHeight: 560
    maximumHeight: 560
    onClosing: be.finish()

    Connections {
        function onDone(t, r) {
            w.busy = false;
            w.raise();
            w.requestActivate();
        }

        target: be
    }

    Item {
        anchors.fill: parent
        anchors.margins: 44
        anchors.bottomMargin: 92

        Column {
            visible: w.step === 0
            anchors.centerIn: parent
            spacing: 12
            width: parent.width

            Ic {
                id: lg

                name: "tern-logo"
                size: 150
                anchors.horizontalCenter: parent.horizontalCenter

                SequentialAnimation on scale {
                    running: true

                    NumberAnimation {
                        from: 0.6
                        to: 1.06
                        duration: 420
                        easing.type: Easing.OutCubic
                    }

                    NumberAnimation {
                        to: 1
                        duration: 180
                    }

                }

            }

            Tx {
                text: "Welcome to Tern"
                font.pixelSize: 36
                font.weight: Font.Bold
                anchors.horizontalCenter: parent.horizontalCenter
            }

            Tx {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                color: Th.dim
                font.pixelSize: 15
                text: "Two quick choices, then it's yours. You can change everything later in Control Panel."
            }

        }

        Column {
            visible: w.step === 1
            width: parent.width
            spacing: 20

            Tx {
                text: "How should it look?"
                font.pixelSize: 27
                font.weight: Font.Bold
            }

            Row {
                spacing: 16

                Repeater {
                    model: [["dock", "Dock", "Menu bar on top and a floating dock"], ["taskbar", "Taskbar", "One bar with apps in the middle"], ["classic", "Classic", "Taskbar with apps on the left"]]

                    Rectangle {
                        width: 220
                        height: 236
                        radius: 18
                        color: Th.card
                        border.width: w.layout === modelData[0] ? 3 : 1
                        border.color: w.layout === modelData[0] ? Th.accent : Th.line

                        Image {
                            x: 12
                            y: 12
                            width: 196
                            height: 122
                            source: "file:///usr/share/wallpapers/TernDay/contents/screenshot.jpg"
                            fillMode: Image.PreserveAspectCrop

                            Rectangle {
                                visible: index === 0
                                width: parent.width
                                height: 8
                                color: "#d9ffffff"
                            }

                            Rectangle {
                                visible: index === 0
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 100
                                width: 112
                                height: 17
                                radius: 6
                                color: "#d9ffffff"
                            }

                            Rectangle {
                                visible: index > 0
                                y: 106
                                width: parent.width
                                height: 16
                                color: "#d9ffffff"
                            }

                            Row {
                                y: index === 0 ? 104 : 109
                                x: index === 2 ? 6 : (parent.width - width) / 2
                                spacing: 4

                                Repeater {
                                    model: ["#5da0c4", "#419cc9", "#d4543d", "#b15772", "#c8523d", "#101619"]

                                    Rectangle {
                                        width: 10
                                        height: 10
                                        radius: 3
                                        color: modelData
                                    }

                                }

                            }

                        }

                        Tx {
                            x: 16
                            y: 148
                            text: modelData[1]
                            font.pixelSize: 17
                            font.weight: Font.Bold
                        }

                        Tx {
                            x: 16
                            y: 174
                            width: 190
                            text: modelData[2]
                            color: Th.dim
                            font.pixelSize: 12
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: w.layout = modelData[0]
                        }

                    }

                }

            }

        }

        Column {
            visible: w.step === 2
            width: parent.width
            spacing: 20

            Tx {
                text: "Light or dark?"
                font.pixelSize: 27
                font.weight: Font.Bold
            }

            Row {
                spacing: 18

                Repeater {
                    model: [[false, "Light", "TernDay"], [true, "Dark", "TernNight"]]

                    Rectangle {
                        width: 337
                        height: 246
                        radius: 18
                        color: Th.card
                        border.width: Th.dark === modelData[0] ? 3 : 1
                        border.color: Th.dark === modelData[0] ? Th.accent : Th.line

                        Image {
                            x: 12
                            y: 12
                            width: 313
                            height: 180
                            source: "file:///usr/share/wallpapers/" + modelData[2] + "/contents/screenshot.jpg"
                            fillMode: Image.PreserveAspectCrop
                        }

                        Tx {
                            x: 18
                            y: 206
                            text: modelData[1]
                            font.pixelSize: 17
                            font.weight: Font.Bold
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                w.busy = true;
                                be.setDark(modelData[0]);
                            }
                        }

                    }

                }

            }

        }

        Column {
            visible: w.step === 3
            width: parent.width
            spacing: 10

            Tx {
                text: "Good to know"
                font.pixelSize: 27
                font.weight: Font.Bold
                bottomPadding: 6
            }

            Repeater {
                model: [["tern-apps", "Press the Start key (next to Alt)", "Opens Start. Type to find anything."], ["tern-run", "Double-click a .exe, .deb or .AppImage", "App Runner shows what it is and runs it."], ["tern-widgets", "Add widgets", "Control Panel, then Widgets. For the desktop and lock screen."], ["tern-users", "Share this PC", "Give everyone their own account in Control Panel, Family and users."], ["spectacle", "Print Screen key", "Takes a screenshot."]]

                Rw {
                    icon: modelData[0]
                    title: modelData[1]
                    sub: modelData[2]
                }

            }

        }

    }

    Row {
        x: 44
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 46
        spacing: 7

        Repeater {
            model: 4

            Rectangle {
                width: index === w.step ? 24 : 8
                height: 8
                radius: 4
                color: index === w.step ? Th.accent : Th.hover

                Behavior on width {
                    NumberAnimation {
                        duration: 160
                    }

                }

            }

        }

    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 44
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 32
        spacing: 10

        Btn {
            visible: w.step > 0
            text: "Back"
            onClicked: w.step--
        }

        Btn {
            visible: w.step === 3 && be.live
            text: "Install on this PC"
            onClicked: {
                be.launch("tern-install");
                w.close();
            }
        }

        Btn {
            primary: true
            busy: w.busy
            text: w.step === 0 ? "Get started" : w.step === 3 ? "Start using Tern" : "Next"
            onClicked: {
                if (w.step === 3) {
                    w.close();
                } else {
                    if (w.step === 1 && w.layout !== "dock") {
                        w.busy = true;
                        be.layout(w.layout);
                    }
                    w.step++;
                }
            }
        }

    }

}
