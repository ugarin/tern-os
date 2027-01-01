import QtGraphicalEffects 1.15
// Tern OS sign-in screen. GPL-3.0-or-later
import QtQuick 2.15
import QtQuick.Controls 2.15
import SddmComponents 2.0

Rectangle {
    id: root

    property int sel: Math.max(0, userModel.lastIndex)
    property int session: Math.max(0, sessionModel.lastIndex)
    property string selName: ""
    property string msg: ""
    property date now: new Date()
    readonly property real k: Math.max(0.75, Math.min(width / 1440, height / 900))
    readonly property bool guest: selName === "guest" || (config.live === "true")

    function go() {
        msg = "";
        sddm.login(selName, guest ? "" : pw.text, session);
    }

    width: 1280
    height: 800
    color: "#131e24"

    Connections {
        function onLoginFailed() {
            root.msg = "That password isn't right";
            pw.text = "";
            pw.forceActiveFocus();
            sh.restart();
        }

        target: sddm
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Image {
        id: bg

        anchors.fill: parent
        source: config.background
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
    }

    Rectangle {
        anchors.fill: parent

        gradient: Gradient {
            GradientStop {
                position: 0
                color: "#59000000"
            }

            GradientStop {
                position: 0.5
                color: "#1f000000"
            }

            GradientStop {
                position: 1
                color: "#73000000"
            }

        }

    }

    Rectangle {
        anchors.fill: parent
        z: 50
        color: "#131e24"
        enabled: false

        NumberAnimation on opacity {
            from: 1
            to: 0
            duration: 700
            easing.type: Easing.OutCubic
        }

    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.09
        spacing: -4 * root.k

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(root.now, "dddd, d MMMM")
            color: "white"
            font.family: "DejaVu Sans Condensed"
            font.pixelSize: 23 * root.k
            font.weight: Font.DemiBold
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, "HH:mm")
            color: "white"
            font.family: "DejaVu Sans Condensed"
            font.pixelSize: 108 * root.k
            font.weight: Font.Bold
            font.letterSpacing: -3
        }

    }

    ListView {
        id: lv

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.47
        height: 160 * root.k
        width: Math.min(root.width - 60, count * 150 * root.k)
        orientation: ListView.Horizontal
        model: userModel
        currentIndex: root.sel
        interactive: contentWidth > width
        clip: false

        delegate: Item {
            readonly property bool on: index === root.sel
            readonly property string uname: name

            width: 150 * root.k
            height: lv.height
            onOnChanged: {
                if (on) {
                    root.selName = name;
                }
            }
            Component.onCompleted: {
                if (on) {
                    root.selName = name;
                }
            }
            opacity: on ? 1 : 0.6
            scale: on ? 1 : 0.82

            Rectangle {
                id: av

                anchors.horizontalCenter: parent.horizontalCenter
                width: 104 * root.k
                height: width
                radius: width / 2
                border.width: on ? 3 : 0
                border.color: "white"

                Text {
                    anchors.centerIn: parent
                    text: (realName || name).charAt(0).toUpperCase()
                    color: "white"
                    font.family: "DejaVu Sans Condensed"
                    font.pixelSize: 46 * root.k
                    font.weight: Font.DemiBold
                }

                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: name === "guest" ? "#b0bcc0" : ["#8cbfdb", "#e6998c", "#7cb89c", "#ebc27b"][index % 4]
                    }

                    GradientStop {
                        position: 1
                        color: name === "guest" ? "#6f7f83" : ["#4194be", "#ca6351", "#2f6d69", "#cb604d"][index % 4]
                    }

                }

            }

            Text {
                anchors.top: av.bottom
                anchors.topMargin: 10 * root.k
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: realName || name
                color: "white"
                font.family: "DejaVu Sans Condensed"
                font.pixelSize: 18 * root.k
                font.weight: Font.DemiBold
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.sel = index;
                    root.msg = "";
                    pw.text = "";
                    pw.forceActiveFocus();
                }
            }

            Behavior on scale {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutCubic
                }

            }

            Behavior on opacity {
                NumberAnimation {
                    duration: 180
                }

            }

        }

    }

    Item {
        id: box

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: lv.bottom
        anchors.topMargin: 14 * root.k
        width: 290 * root.k
        height: 46 * root.k

        TextField {
            id: pw

            anchors.fill: parent
            visible: !root.guest
            focus: true
            echoMode: TextInput.Password
            passwordCharacter: "●"
            color: "white"
            font.family: "DejaVu Sans Condensed"
            font.pixelSize: 15 * root.k
            leftPadding: 20 * root.k
            rightPadding: 50 * root.k
            placeholderText: "Password"
            placeholderTextColor: "#b3ffffff"
            onAccepted: root.go()
            Keys.onLeftPressed: {
                if (text === "" && root.sel > 0) {
                    root.sel--;
                }
            }
            Keys.onRightPressed: {
                if (text === "" && root.sel < lv.count - 1) {
                    root.sel++;
                }
            }

            background: Rectangle {
                radius: height / 2
                color: "#33ffffff"
                border.width: 1
                border.color: "#66ffffff"
            }

        }

        Rectangle {
            visible: !root.guest
            anchors.right: parent.right
            anchors.rightMargin: 5 * root.k
            anchors.verticalCenter: parent.verticalCenter
            width: 36 * root.k
            height: width
            radius: width / 2
            color: pw.text.length ? "white" : "#40ffffff"

            Text {
                anchors.centerIn: parent
                text: "→"
                color: pw.text.length ? "#2f3b41" : "white"
                font.pixelSize: 19 * root.k
                font.weight: Font.Bold
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.go()
            }

        }

        Rectangle {
            visible: root.guest
            anchors.fill: parent
            radius: height / 2
            color: "white"

            Text {
                anchors.centerIn: parent
                text: root.selName === "guest" ? "Start guest session" : "Start"
                color: "#2f3b41"
                font.family: "DejaVu Sans Condensed"
                font.pixelSize: 15 * root.k
                font.weight: Font.Bold
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.go()
            }

        }

        SequentialAnimation {
            id: sh

            loops: 2

            NumberAnimation {
                target: box
                property: "anchors.horizontalCenterOffset"
                to: 12
                duration: 55
            }

            NumberAnimation {
                target: box
                property: "anchors.horizontalCenterOffset"
                to: -12
                duration: 90
            }

            NumberAnimation {
                target: box
                property: "anchors.horizontalCenterOffset"
                to: 0
                duration: 55
            }

        }

    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: box.bottom
        anchors.topMargin: 12 * root.k
        text: root.msg || (keyboard.capsLock ? "Caps Lock is on" : "")
        color: "white"
        font.family: "DejaVu Sans Condensed"
        font.pixelSize: 14 * root.k
        font.weight: Font.Medium
    }

    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 26 * root.k
        spacing: 12 * root.k

        Repeater {
            model: [["Sleep", sddm.canSuspend], ["Restart", sddm.canReboot], ["Shut down", sddm.canPowerOff]]

            Rectangle {
                visible: modelData[1]
                width: pt.implicitWidth + 32 * root.k
                height: 40 * root.k
                radius: height / 2
                color: pm.containsMouse ? "#4dffffff" : "#26ffffff"

                Text {
                    id: pt

                    anchors.centerIn: parent
                    text: modelData[0]
                    color: "white"
                    font.family: "DejaVu Sans Condensed"
                    font.pixelSize: 13 * root.k
                    font.weight: Font.DemiBold
                }

                MouseArea {
                    id: pm

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: index === 0 ? sddm.suspend() : index === 1 ? sddm.reboot() : sddm.powerOff()
                }

            }

        }

    }

}
