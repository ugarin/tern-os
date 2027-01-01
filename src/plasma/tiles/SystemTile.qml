import QtQuick 2.15
import org.kde.plasma.core 2.0 as PlasmaCore
import org.kde.ksysguard.sensors 1.0 as S
Tile {
    id: t
    readonly property int pace: lively ? 3000 : 6000   // redrawing costs power, so rings step instead of animating all day
    property bool fresh: true; Timer { interval: 2600; running: true; onTriggered: t.fresh = false }
    S.Sensor { id: cpu; sensorId: "cpu/all/usage"; updateRateLimit: t.pace }
    S.Sensor { id: mem; sensorId: "memory/physical/usedPercent"; updateRateLimit: t.pace*2 }
    S.Sensor { id: disk; sensorId: "disk/all/usedPercent"; updateRateLimit: 30000 }
    PlasmaCore.DataSource { id: pm; engine: "powermanagement"; connectedSources: ["Battery", "AC Adapter"] }
    readonly property var bat: pm.data["Battery"] || {}
    readonly property bool hasBat: bat["Has Battery"] === true
    readonly property var items: [{n: "CPU", v: +cpu.value || 0, c: "#4f8dff"}, {n: "Memory", v: +mem.value || 0, c: "#a25bf2"}, {n: "Disk", v: +disk.value || 0, c: "#ff9d2e"}, hasBat ? {n: "Battery", v: bat["Percent"] || 0, c: "#2fc46a"} : {n: "Power", v: 100, c: "#2fc46a", s: "AC"}]
    Grid { anchors.centerIn: parent; columns: t.wide ? 4 : 2; columnSpacing: t.wide ? 16*t.u : 14*t.u; rowSpacing: 8*t.u
        Repeater { model: 4; Column { spacing: 3*t.u; readonly property var it: t.items[index]
            Item { width: (t.wide ? 64 : 48)*t.u; height: width; anchors.horizontalCenter: parent.horizontalCenter
                Canvas { id: cv; anchors.fill: parent; antialiasing: true; property real v: Math.round(parent.parent.it.v); Behavior on v { enabled: t.fresh && t.lively; NumberAnimation { duration: 600; easing.type: Easing.OutCubic } } onVChanged: requestPaint(); onWidthChanged: requestPaint()
                    property color track: t.faint; onTrackChanged: requestPaint(); property string col: parent.parent.it.c; onColChanged: requestPaint()
                    onPaint: { var c = getContext("2d"), lw = width*.13; c.reset(); c.lineWidth = lw; c.lineCap = "round"; c.strokeStyle = track; c.beginPath(); c.arc(width/2, height/2, width/2-lw/2-1, 0, 2*Math.PI); c.stroke(); if (v < .5) return; c.strokeStyle = col; c.beginPath(); c.arc(width/2, height/2, width/2-lw/2-1, -Math.PI/2, -Math.PI/2 + 2*Math.PI*Math.min(v, 99.99)/100); c.stroke() } }
                Text { anchors.centerIn: parent; text: parent.parent.it.s || Math.round(parent.parent.it.v); color: t.ink; font.pixelSize: parent.width*.29; font.weight: Font.DemiBold } }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.it.n; color: t.dim; font.pixelSize: 10.5*t.u; font.weight: Font.Medium } } } }
}
