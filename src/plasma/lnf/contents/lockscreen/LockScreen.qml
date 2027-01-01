import Qt.labs.platform 1.1 as Labs
import QtGraphicalEffects 1.15
// Tern OS lock screen: big clock, widgets you choose, password. GPL-3.0-or-later
import QtQuick 2.15
import QtQuick.Controls 2.15
import org.kde.plasma.core 2.0 as PlasmaCore
import org.kde.plasma.private.sessions 2.0
import org.tern.widgets 1.0

Item {
    id: root

    property bool viewVisible: false
    property bool suspendToRamSupported: false
    property bool suspendToDiskSupported: false
    property string notification
    property bool active: false // password field visible
    property bool noPass: false
    property var cfg: ({
        "widgets": ["weather", "calendar", "system", "music"],
        "clock": "bold",
        "light": false
    })
    property date now: new Date()
    readonly property real k: Math.max(0.75, Math.min(width / 1440, height / 900))
    property bool prompted: false

    signal clearPassword()
    signal suspendToDisk()
    signal suspendToRam()

    implicitWidth: 1280
    implicitHeight: 800
    Component.onCompleted: {
        var x = new XMLHttpRequest();
        x.onreadystatechange = function() {
            if (x.readyState === 4) {
                try {
                var c = JSON.parse(x.responseText);
                cfg = Object.assign({
                }, cfg, c);
            } catch (e) {
            };
            }
        };
        x.open("GET", Labs.StandardPaths.writableLocation(Labs.StandardPaths.HomeLocation) + "/.config/tern/lock.json");
        x.send();
        key.forceActiveFocus();
    }
    onActiveChanged: {
        if (active) {
            pw.forceActiveFocus();
            authenticator.tryUnlock();
        } else {
            pw.text = "";
            key.forceActiveFocus();
        }
    }
    onClearPassword: pw.text = ""

    Connections {
        function onFailed() {
            root.notification = "That password isn't right";
            pw.text = "";
            shake.restart();
            grace.restart();
        }

        function onSucceeded() {
            if (root.noPass || pw.text.length || root.prompted)
                Qt.quit();
            else
                root.noPass = true;
        }

        function onInfoMessage(msg) {
            root.notification = msg;
        }

        function onErrorMessage(msg) {
            root.notification = msg;
        }

        function onPrompt(msg) {
            root.prompted = true;
            pw.forceActiveFocus();
        }

        function onPromptForSecret(msg) {
            root.prompted = true;
            pw.forceActiveFocus();
        }

        target: authenticator
    }

    Timer {
        id: grace

        interval: 2500
        onTriggered: {
            root.notification = "";
            authenticator.tryUnlock();
        }
    }

    Timer {
        interval: 20000
        running: root.active && pw.text.length === 0 && !root.noPass
        onTriggered: root.active = false
    }

    SessionManagement {
        id: sm
    }

    PlasmaCore.DataSource {
        engine: "time"
        connectedSources: ["Local"]
        interval: 1000
        onNewData: root.now = new Date()
    }

    PlasmaCore.DataSource {
        id: caps

        engine: "keystate"
        connectedSources: "Caps Lock"
    }

    ShaderEffectSource {
        id: src

        sourceItem: wallpaper
        smooth: true
        width: Math.max(1, root.width / 6)
        height: Math.max(1, root.height / 6)
        textureSize: Qt.size(width, height)
        visible: false
        live: root.active
        hideSource: false
    }

    FastBlur {
        anchors.fill: parent
        source: src
        radius: 32
        opacity: root.active ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: 260
            }

        }

    }

    Rectangle {
        anchors.fill: parent

        gradient: Gradient {
            GradientStop {
                position: 0
                color: "#66000000"
            }

            GradientStop {
                position: 0.45
                color: "#14000000"
            }

            GradientStop {
                position: 1
                color: "#73000000"
            }

        }

    }

    Item {
        id: key

        anchors.fill: parent
        focus: true
        Keys.onPressed: {
            if (event.key === Qt.Key_Escape)
                return ;

            root.active = true;
            if (event.text.length && event.text.charCodeAt(0) > 31)
                pw.text = event.text;

            event.accepted = true;
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.ArrowCursor
        onClicked: root.active ? pw.forceActiveFocus() : root.active = true
    }
    // clock

    Column {
        id: clock

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * (root.active ? 0.07 : 0.11)
        spacing: -6 * root.k

        ParallelAnimation {
            running: true

            NumberAnimation {
                target: ct
                property: "y"
                from: -40
                to: 0
                duration: 620
                easing.type: Easing.OutCubic
            }

            NumberAnimation {
                target: clock
                property: "opacity"
                from: 0
                to: 1
                duration: 420
            }

        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(root.now, "dddd, d MMMM")
            color: "white"
            font.pixelSize: 25 * root.k
            font.weight: Font.DemiBold
            style: Text.Raised
            styleColor: "#30000000"
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, /ap/i.test(Qt.locale().timeFormat(Locale.ShortFormat)) ? "h:mm AP" : "HH:mm").replace(/\s?[AP]M/i, "")
            color: "white"
            font.pixelSize: 128 * root.k
            font.weight: root.cfg.clock === "thin" ? Font.Light : root.cfg.clock === "regular" ? Font.Medium : Font.Bold
            font.letterSpacing: -3 * root.k
            style: Text.Raised
            styleColor: "#30000000"
        }

        transform: Translate {
            id: ct
        }

        Behavior on y {
            NumberAnimation {
                duration: 320
                easing.type: Easing.OutCubic
            }

        }

    }
    // widgets chosen in Control Panel > Widgets

    Row {
        id: strip

        readonly property real room: root.width - 80
        readonly property real full: {
            var a = 0, w = root.cfg.widgets;
            for (var i = 0; i < w.length; i++) a += (w[i] === "system" || w[i] === "music" ? 276 : 132) + 14
            return a * root.k;
        }

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: clock.bottom
        anchors.topMargin: 22 * root.k
        spacing: 14 * root.k
        opacity: root.active ? 0 : 1
        visible: opacity > 0
        scale: Math.min(1, room / Math.max(1, full))
        transformOrigin: Item.Top

        Repeater {
            model: root.cfg.widgets

            Loader {
                readonly property var srcs: ({
                    "weather": "WeatherTile",
                    "calendar": "CalendarTile",
                    "system": "SystemTile",
                    "music": "MusicTile",
                    "clock": "ClockTile",
                    "photos": "PhotosTile"
                })

                height: 132 * root.k
                width: (modelData === "system" || modelData === "music" ? 276 : 132) * root.k
                sourceComponent: ({
                    "weather": cw,
                    "calendar": cc,
                    "system": cs,
                    "music": cm,
                    "clock": ck,
                    "photos": cp
                })[modelData] || null
            }

        }

        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }

        }

    }

    Component {
        id: cw

        WeatherTile {
            glass: true
            delay: 160
        }

    }

    Component {
        id: cc

        CalendarTile {
            glass: true
            delay: 250
        }

    }

    Component {
        id: cs

        SystemTile {
            glass: true
            delay: 340
        }

    }

    Component {
        id: cm

        MusicTile {
            glass: true
            delay: 430
        }

    }
    // hint

    Component {
        id: ck

        ClockTile {
            glass: true
        }

    }

    Component {
        id: cp

        PhotosTile {
            glass: true
        }

    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 46 * root.k
        text: "Click or press any key to unlock"
        color: "white"
        font.pixelSize: 15 * root.k
        font.weight: Font.Medium
        opacity: root.active ? 0 : 0.85

        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }

        }

    }
    // sign in

    Column {
        id: login

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.52 + (root.active ? 0 : 40)
        spacing: 14 * root.k
        opacity: root.active ? 1 : 0
        visible: opacity > 0

        Item {
            width: 104 * root.k
            height: width
            anchors.horizontalCenter: parent.horizontalCenter

            Rectangle {
                anchors.fill: parent
                radius: width / 2

                Text {
                    anchors.centerIn: parent
                    text: String(kscreenlocker_userName).charAt(0).toUpperCase()
                    color: "white"
                    font.pixelSize: 48 * root.k
                    font.weight: Font.DemiBold
                }

                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: "#8cbfdb"
                    }

                    GradientStop {
                        position: 1
                        color: "#4194be"
                    }

                }

            }

            Image {
                id: face

                anchors.fill: parent
                source: kscreenlocker_userImage ? "file://" + String(kscreenlocker_userImage).replace("file://", "") : ""
                visible: false
                sourceSize.width: 256
                fillMode: Image.PreserveAspectCrop
            }

            Rectangle {
                id: fm

                anchors.fill: parent
                radius: width / 2
                visible: false
            }

            OpacityMask {
                anchors.fill: parent
                source: face
                maskSource: fm
                visible: face.status === Image.Ready
            }

        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: kscreenlocker_userName
            color: "white"
            font.pixelSize: 22 * root.k
            font.weight: Font.DemiBold
        }

        Item {
            width: 290 * root.k
            height: 46 * root.k
            anchors.horizontalCenter: parent.horizontalCenter

            TextField {
                id: pw

                visible: !root.noPass
                anchors.fill: parent
                enabled: !grace.running
                echoMode: TextInput.Password
                passwordCharacter: "●"
                color: "white"
                font.pixelSize: 15 * root.k
                leftPadding: 20 * root.k
                rightPadding: 48 * root.k
                verticalAlignment: Text.AlignVCenter
                placeholderText: "Password"
                placeholderTextColor: "#b3ffffff"
                selectionColor: "#80ffffff"
                onAccepted: {
                    if (text.length) {
                        authenticator.respond(text);
                    }
                }
                Keys.onEscapePressed: root.active = false

                background: Rectangle {
                    radius: height / 2
                    color: "#33ffffff"
                    border.width: 1
                    border.color: "#59ffffff"
                }

            }

            Rectangle {
                visible: !root.noPass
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
                    font.family: "DejaVu Sans Condensed"
                    color: pw.text.length ? "#2f3b41" : "white"
                    font.pixelSize: 19 * root.k
                    font.weight: Font.Bold
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pw.accepted()
                }

            }

            Rectangle {
                visible: root.noPass
                anchors.fill: parent
                radius: height / 2
                color: "white"

                Text {
                    anchors.centerIn: parent
                    text: "Unlock"
                    color: "#2f3b41"
                    font.pixelSize: 16 * root.k
                    font.weight: Font.Bold
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Qt.quit()
                }

            }

            SequentialAnimation {
                id: shake

                loops: 2

                NumberAnimation {
                    target: login
                    property: "anchors.horizontalCenterOffset"
                    to: 12
                    duration: 55
                }

                NumberAnimation {
                    target: login
                    property: "anchors.horizontalCenterOffset"
                    to: -12
                    duration: 90
                }

                NumberAnimation {
                    target: login
                    property: "anchors.horizontalCenterOffset"
                    to: 0
                    duration: 55
                }

            }

        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            height: 20 * root.k
            text: root.notification || ((caps.data["Caps Lock"] || {
            })["Locked"] ? "Caps Lock is on" : "")
            color: "white"
            font.pixelSize: 14 * root.k
            font.weight: Font.Medium
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 240
            }

        }

        Behavior on y {
            NumberAnimation {
                duration: 300
                easing.type: Easing.OutCubic
            }

        }

    }

    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 28 * root.k
        spacing: 12 * root.k
        opacity: root.active ? 1 : 0
        visible: opacity > 0

        Repeater {
            model: [["system-switch-user", sm.canSwitchUser], ["system-suspend", root.suspendToRamSupported]]

            Rectangle {
                visible: modelData[1]
                width: 46 * root.k
                height: width
                radius: width / 2
                color: hb.containsMouse ? "#4dffffff" : "#26ffffff"

                PlasmaCore.IconItem {
                    anchors.centerIn: parent
                    width: 22 * root.k
                    height: width
                    source: modelData[0]
                    colorGroup: PlasmaCore.Theme.ComplementaryColorGroup
                }

                MouseArea {
                    id: hb

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: index === 0 ? sm.switchUser() : root.suspendToRam()
                }

            }

        }

        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }

        }

    }

}
