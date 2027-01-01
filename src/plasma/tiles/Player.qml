import QtQuick 2.15
import org.kde.plasma.core 2.0 as PlasmaCore

// whatever is playing anywhere: Firefox, VLC, Music, a linked phone
Item {
    id: p

    readonly property var d: mp.data["@multiplex"] || {
    }
    readonly property var md: d.Metadata || {
    }
    readonly property bool on: !!md["xesam:title"]
    readonly property bool playing: d.PlaybackStatus === "Playing"
    readonly property string title: on ? md["xesam:title"] : "Nothing playing"
    readonly property string artist: on ? String(md["xesam:artist"] || d.Identity || "") : "Play something to see it here"
    readonly property string art: md["mpris:artUrl"] || ""
    readonly property real length: (md["mpris:length"] || 0) / 1e+06
    property real pos: 0

    function sync() {
        op("GetPosition");
        pos = (d.Position || 0) / 1e+06;
    }

    function op(n, args) {
        if (!d || !d.Identity)
            return ;

        var s = mp.serviceForSource("@multiplex"), o = s.operationDescription(n);
        for (var k in (args || {
        })) o[k] = args[k]
        s.startOperationCall(o);
    }

    function toggle() {
        op("PlayPause");
    }

    function next() {
        op("Next");
    }

    function prev() {
        op("Previous");
    }

    function seek(sec) {
        op("SetPosition", {
            "microseconds": Math.round(sec * 1e+06)
        });
        pos = sec;
    }

    function time(s) {
        s = Math.max(0, Math.round(s));
        return Math.floor(s / 60) + ":" + ("0" + s % 60).slice(-2);
    }

    onTitleChanged: sync()
    onPlayingChanged: sync()

    PlasmaCore.DataSource {
        id: mp

        engine: "mpris2"
        connectedSources: ["@multiplex"]
    }

    Connections {
        function onDataChanged() {
            if (p.d.Position !== undefined && Math.abs(p.d.Position / 1e+06 - p.pos) > 2)
                p.pos = p.d.Position / 1e+06;

        }

        target: mp
    }

    Timer {
        interval: 1000
        repeat: true
        running: p.playing
        onTriggered: p.pos = Math.min(p.length || 1e+09, p.pos + 1)
    }

}
