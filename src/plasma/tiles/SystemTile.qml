import QtQuick 2.15
import org.kde.ksysguard.sensors 1.0 as S
import org.kde.plasma.core 2.0 as PlasmaCore

Tile {
    id: t

    readonly property int pace: lively ? 3000 : 6000 // redrawing costs power, so rings step instead of animating all day
    property bool fresh: true
    readonly property var bat: pm.data["Battery"] || {
    }
    readonly property bool hasBat: bat["Has Battery"] === true
    readonly property var items: [{
        "n": "CPU",
        "v": +cpu.value || 0,
        "c": "#63aed3"
    }, {
        "n": "Memory",
        "v": +mem.value || 0,
        "c": "#bf778c"
    }, {
        "n": "Disk",
        "v": +disk.value || 0,
        "c": "#e2a53c"
    }, hasBat ? {
        "n": "Battery",
        "v": bat["Percent"] || 0,
        "c": "#508f72"
    } : {
        "n": "Power",
        "v": 100,
        "c": "#508f72",
        "s": "AC"
    }]

    Timer {
        interval: 2600
        running: true
        onTriggered: t.fresh = false
    }

    S.Sensor {
        id: cpu

        sensorId: "cpu/all/usage"
        updateRateLimit: t.pace
    }

    S.Sensor {
        id: mem

        sensorId: "memory/physical/usedPercent"
        updateRateLimit: t.pace * 2
    }

    S.Sensor {
        id: disk

        sensorId: "disk/all/usedPercent"
        updateRateLimit: 30000
    }

    PlasmaCore.DataSource {
        id: pm

        engine: "powermanagement"
        connectedSources: ["Battery", "AC Adapter"]
    }

    Grid {
        anchors.centerIn: parent
        columns: t.wide ? 4 : 2
        columnSpacing: t.wide ? 16 * t.u : 14 * t.u
        rowSpacing: 8 * t.u

        Repeater {
            model: 4

            Column {
                readonly property var it: t.items[index]

                spacing: 3 * t.u

                Item {
                    width: (t.wide ? 64 : 48) * t.u
                    height: width
                    anchors.horizontalCenter: parent.horizontalCenter

                    Canvas {
                        id: cv

                        property real v: Math.round(parent.parent.it.v)
                        property color track: t.faint
                        property string col: parent.parent.it.c

                        anchors.fill: parent
                        antialiasing: true
                        onVChanged: requestPaint()
                        onWidthChanged: requestPaint()
                        onTrackChanged: requestPaint()
                        onColChanged: requestPaint()
                        onPaint: {
                            var c = getContext("2d"), lw = width * 0.13;
                            c.reset();
                            c.lineWidth = lw;
                            c.lineCap = "round";
                            c.strokeStyle = track;
                            c.beginPath();
                            c.arc(width / 2, height / 2, width / 2 - lw / 2 - 1, 0, 2 * Math.PI);
                            c.stroke();
                            if (v < 0.5)
                                return ;

                            c.strokeStyle = col;
                            c.beginPath();
                            c.arc(width / 2, height / 2, width / 2 - lw / 2 - 1, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * Math.min(v, 99.99) / 100);
                            c.stroke();
                        }

                        Behavior on v {
                            enabled: t.fresh && t.lively

                            NumberAnimation {
                                duration: 600
                                easing.type: Easing.OutCubic
                            }

                        }

                    }

                    Text {
                        anchors.centerIn: parent
                        text: parent.parent.it.s || Math.round(parent.parent.it.v)
                        color: t.ink
                        font.pixelSize: parent.width * 0.29
                        font.weight: Font.DemiBold
                    }

                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: parent.it.n
                    color: t.dim
                    font.pixelSize: 10.5 * t.u
                    font.weight: Font.Medium
                }

            }

        }

    }

}
