import QtQuick 2.15
import Tern 1.0

// Everything that talks to an AI service, in one place, off unless asked for
Card {
    id: c
    property var w
    property var s: be.claude()

    Connections {
        target: be
        function onDone(tag, r) {
            if (tag === "admin:install-claude" || tag === "admin:remove-claude") c.s = be.claude()
        }
    }
    Tx { text: "AI"; font.weight: Font.Bold }
    Tx { width: parent.width; color: Th.dim; font.pixelSize: 12; text: "Nothing in this system uses AI by itself. Firefox's AI features start switched off; you can change that in Firefox, under Settings." }
    Rw { icon: "tern-claude"; title: "Claude"; sub: c.s.installed ? "Installed" : "Not installed. Made by Anthropic, needs an account and the internet."
        Btn { text: c.s.installed ? "Remove" : "Install"; busy: w.busy.indexOf("-claude") > 0; onClicked: w.admin([c.s.installed ? "remove-claude" : "install-claude"]) } }
    Rw { title: "Show Claude in the Start menu"; Sw { on: c.s.shown; onToggled: { be.showClaude(v); c.s = be.claude() } } }
}
