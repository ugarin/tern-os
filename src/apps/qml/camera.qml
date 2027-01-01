import QtQuick 2.15
import Tern 1.0
import TernCam 1.0

Win {
    id: w

    property string mode: "photo"
    property string look: "none"
    property bool mirror: true
    property int delay: 0
    property int left: 0
    property int secs: 0
    property string last: be.last()
    property bool grid: false
    property int burst: 0
    property var cams: be.cams()

    function snap() {
        var p = be.photo(mode === "square");
        if (p) {
            last = p;
            fl.restart();
        }
    }

    function shoot() {
        if (mode === "video") {
            be.record();
            secs = 0;
            return ;
        }
        if (delay && !left) {
            left = delay;
            ct.start();
        } else if (!left) {
            snap();
        }
    }

    title: "Camera"
    width: 980
    height: 700
    minimumWidth: 720
    minimumHeight: 520
    color: "black"
    Component.onCompleted: be.begin()
    onClosing: {
        if (be.recording)
            be.record();

        be.end();
    }

    Connections {
        function onDone(t, r) {
            if (r.msg)
                toast.show(r.msg, r.ok);

        }

        target: be
    }

    Timer {
        id: ct

        interval: 1000
        repeat: true
        onTriggered: {
            if (--w.left <= 0) {
                stop();
                w.left = 0;
                w.snap();
            }
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: be.recording
        onTriggered: w.secs++
    }

    Timer {
        interval: 220
        repeat: true
        running: sm.pressed && sm.long_ && w.mode !== "video"
        onTriggered: {
            w.snap();
            w.burst++;
        }
    }

    Timer {
        interval: 3000
        repeat: true
        running: !be.live
        onTriggered: {
            w.cams = be.cams();
            if (w.cams.length)
                be.begin();

        }
    }

    Item {
        focus: true
        Keys.onSpacePressed: w.shoot()
        Keys.onReturnPressed: w.shoot()
    }

    CamView {
        anchors.fill: parent
        visible: be.live
    }

    Column {
        visible: !be.live
        anchors.centerIn: parent
        spacing: 12

        Ic {
            name: "camera"
            size: 90
            anchors.horizontalCenter: parent.horizontalCenter
        }

        Tx {
            text: "No camera found"
            color: "white"
            font.pixelSize: 21
            font.weight: Font.Bold
            anchors.horizontalCenter: parent.horizontalCenter
        }

        Tx {
            text: "Plug in a webcam and it starts by itself."
            color: "#b5bec1"
            anchors.horizontalCenter: parent.horizontalCenter
        }

    }

    Rectangle {
        visible: w.mode === "square"
        width: (parent.width - parent.height) / 2
        height: parent.height
        color: "#99000000"
    }

    Rectangle {
        visible: w.mode === "square"
        anchors.right: parent.right
        width: (parent.width - parent.height) / 2
        height: parent.height
        color: "#99000000"
    }

    Repeater {
        model: w.grid ? 4 : 0

        Rectangle {
            color: "#66ffffff"
            width: index < 2 ? 1 : w.width
            height: index < 2 ? w.height : 1
            x: index < 2 ? w.width * (index + 1) / 3 : 0
            y: index < 2 ? 0 : w.height * (index - 1) / 3
        }

    }

    Rectangle {
        id: flash

        anchors.fill: parent
        color: "white"
        opacity: 0

        NumberAnimation on opacity {
            id: fl

            running: false
            from: 0.9
            to: 0
            duration: 320
        }

    }

    Tx {
        visible: w.left > 0
        anchors.centerIn: parent
        text: w.left
        color: "white"
        font.pixelSize: 160
        font.weight: Font.Light
    }

    Rectangle {
        visible: be.recording
        anchors.horizontalCenter: parent.horizontalCenter
        y: 18
        width: 92
        height: 32
        radius: 16
        color: "#c45b48"

        Tx {
            anchors.centerIn: parent
            text: Math.floor(w.secs / 60) + ":" + ("0" + w.secs % 60).slice(-2)
            color: "white"
            font.weight: Font.Bold
        }

    }

    Row {
        x: 18
        y: 18
        spacing: 8
        visible: !be.recording

        P {
            t: w.delay ? w.delay + " s timer" : "Timer off"
            on: w.delay > 0
            onGo: w.delay = w.delay === 0 ? 3 : w.delay === 3 ? 10 : 0
        }

        P {
            t: "Mirror"
            on: w.mirror
            onGo: {
                w.mirror = !w.mirror;
                be.setMirror(w.mirror);
            }
        }

        P {
            t: "Grid"
            on: w.grid
            onGo: w.grid = !w.grid
        }

        Repeater {
            model: w.cams.length > 1 ? w.cams : []

            P {
                t: modelData.name
                onGo: be.setCam(modelData.id)
            }

        }

    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 178

        Row {
            visible: !be.recording
            anchors.horizontalCenter: parent.horizontalCenter
            y: 6
            spacing: 6

            Repeater {
                model: [["none", "Original"], ["vivid", "Vivid"], ["warm", "Warm"], ["cool", "Cool"], ["mono", "Mono"], ["noir", "Noir"], ["retro", "Retro"], ["soft", "Soft"]]

                P {
                    t: modelData[1]
                    on: w.look === modelData[0]
                    onGo: {
                        w.look = modelData[0];
                        be.setLook(w.look);
                    }
                }

            }

        }

        Row {
            visible: !be.recording
            anchors.horizontalCenter: parent.horizontalCenter
            y: 50
            spacing: 22

            Repeater {
                model: [["video", "VIDEO"], ["photo", "PHOTO"], ["square", "SQUARE"]]

                Tx {
                    text: modelData[1]
                    color: w.mode === modelData[0] ? "#e6b156" : "white"
                    font.pixelSize: 13
                    font.weight: Font.Bold

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -8
                        cursorShape: Qt.PointingHandCursor
                        onClicked: w.mode = modelData[0]
                    }

                }

            }

        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 84
            width: 76
            height: 76
            radius: 38
            color: "transparent"
            border.width: 4
            border.color: "white"

            Rectangle {
                anchors.centerIn: parent
                width: be.recording ? 30 : sm.pressed ? 54 : 61
                height: width
                radius: be.recording ? 7 : width / 2
                color: w.mode === "video" ? "#d8634f" : "white"

                Behavior on width {
                    NumberAnimation {
                        duration: 130
                    }

                }

            }

            MouseArea {
                id: sm

                property bool long_: false

                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onPressed: {
                    long_ = false;
                    w.burst = 0;
                }
                onPressAndHold: long_ = true
                onReleased: {
                    if (long_ && w.burst) {
                        toast.show(w.burst + " photos taken");
                    }
                }
                onClicked: {
                    if (!long_) {
                        w.shoot();
                    }
                }
            }

        }

        Rectangle {
            x: 34
            y: 92
            width: 60
            height: 60
            radius: 14
            color: "#33ffffff"
            clip: true
            border.width: 2
            border.color: "#99ffffff"

            Image {
                anchors.fill: parent
                anchors.margins: 2
                source: w.last
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 160
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (w.last) {
                        be.open(w.last);
                    }
                }
            }

        }

        gradient: Gradient {
            GradientStop {
                position: 0
                color: "#00000000"
            }

            GradientStop {
                position: 0.5
                color: "#a6000000"
            }

            GradientStop {
                position: 1
                color: "#d9000000"
            }

        }

    }

    Toast {
        id: toast
    }

    component P: Rectangle {
        property string t
        property bool on

        signal go()

        width: pt.implicitWidth + 24
        height: 32
        radius: 16
        color: on ? "#e6b156" : "#66000000"

        Tx {
            id: pt

            anchors.centerIn: parent
            text: t
            color: on ? "#222" : "white"
            font.pixelSize: 12
            font.weight: Font.DemiBold
            wrapMode: Text.NoWrap
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: go()
        }

    }

}
