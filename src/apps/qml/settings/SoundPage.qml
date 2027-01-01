import QtQuick 2.15
import Tern 1.0

Page {
    id: p
    property var w
    property var s: null
    readonly property var out: s ? s.outputs.find(function (d) { return d.on }) || s.outputs[0] : null
    readonly property var mic: s ? s.inputs.find(function (d) { return d.on }) || s.inputs[0] : null

    title: "Sound"
    onVisibleChanged: if (visible) be.sound()
    Connections {
        target: be
        function onDone(tag, r) {
            if (tag === "sound" && r.ok !== undefined) p.s = r
            if (tag === "sound-change") be.sound()
        }
    }
    Timer { interval: 2500; repeat: true; running: p.visible && w.active; onTriggered: be.sound() }

    Card {
        Tx { text: "Output"; font.weight: Font.Bold }
        Tx { visible: !!p.s && !p.out; text: "No speaker or headphones found."; color: Th.dim }
        Level {
            visible: !!p.out
            icon: "tern-sound"
            to: p.s && p.s.boost ? 150 : 100
            value: p.out ? p.out.vol : 0
            muted: !!p.out && p.out.mute
            canMute: true
            onMute: be.soundMute("output", p.out.id, on)
            onChanged: be.soundVolume("output", p.out.id, v)
        }
        Repeater {
            model: p.s && p.s.outputs.length > 1 ? p.s.outputs : []
            Choice { label: modelData.name; on: modelData.on; onPicked: be.soundDefault("output", modelData.id) }
        }
        Row {
            spacing: 8
            Btn { text: "Play a test sound"; enabled: !!p.out; onClicked: be.soundTest() }
            Btn { text: p.out && p.out.mute ? "Unmute" : "Mute"; enabled: !!p.out; onClicked: be.soundMute("output", p.out.id, !p.out.mute) }
        }
    }
    Card {
        Tx { text: "Microphone"; font.weight: Font.Bold }
        Tx { visible: !!p.s && !p.mic; text: "No microphone found."; color: Th.dim }
        Level {
            visible: !!p.mic
            icon: "tern-recorder"
            value: p.mic ? p.mic.vol : 0
            muted: !!p.mic && p.mic.mute
            canMute: true
            onMute: be.soundMute("input", p.mic.id, on)
            onChanged: be.soundVolume("input", p.mic.id, v)
        }
        Repeater {
            model: p.s && p.s.inputs.length > 1 ? p.s.inputs : []
            Choice { label: modelData.name; on: modelData.on; onPicked: be.soundDefault("input", modelData.id) }
        }
        Rw {
            title: "Test the microphone"
            sub: "Record a few seconds and listen back"
            Btn { text: "Open Voice Memos"; onClicked: be.launch("tern-recorder") }
        }
    }
    Card {
        Tx { text: "Apps"; font.weight: Font.Bold }
        Tx { visible: !p.s || !p.s.apps.length; text: "Apps show up here while they play something."; color: Th.dim; font.pixelSize: 13 }
        Repeater {
            model: p.s ? p.s.apps : []
            Level {
                title: modelData.name
                icon: modelData.icon
                value: modelData.vol
                muted: modelData.mute
                canMute: true
                onMute: be.soundMute("app", modelData.id, on)
                onChanged: be.soundVolume("app", modelData.id, v)
            }
        }
    }
    Card {
        Rw { title: "Louder than 100%"; sub: "Helps with quiet recordings. Can crackle and strain small speakers."; Sw { on: !!p.s && p.s.boost; onToggled: { be.soundOption("boost", v); be.sound() } } }
        Rw { title: "Start-up chime"; sub: "Plays when you sign in"; Sw { on: !!p.s && p.s.startup; onToggled: { be.soundOption("startup", v); be.sound() } } }
        Rw { title: "Sounds for alerts and buttons"; Sw { on: !!p.s && p.s.effects; onToggled: { be.soundOption("effects", v); be.sound() } } }
        Rw { title: "More"; sub: "Profiles for HDMI, surround and studio cards"; Btn { text: "Open"; onClicked: be.kcm("kcm_pulseaudio") } }
    }
}
