import QtQuick 2.15
import Tern 1.0

Page {
    id: p
    property var w
    property var s: null
    property string busy: ""

    title: "Language and time"
    onVisibleChanged: if (visible) be.region()
    Connections {
        target: be
        function onDone(tag, r) {
            if (tag === "region" && r.zones) p.s = r
            if (tag === "region-change") {
                p.busy = ""
                toast.show(r.msg, r.ok)
                be.region()
            }
            if (tag === "admin:timezone" || tag === "admin:clock") be.region()
        }
    }

    Card {
        Rw {
            title: "Language"
            sub: "Menus, dates and spelling. Translations download the first time, so stay online."
            Spin { visible: p.busy === "lang"; anchors.verticalCenter: parent.verticalCenter }
            Pick { options: p.s ? p.s.langs.map(function (l) { return [l.id, l.name] }) : []; value: p.s ? p.s.lang : ""; onPicked: { p.busy = "lang"; be.setLanguage(v) } }
        }
        Rw { title: "Number, currency and paper formats"; Btn { text: "Open"; onClicked: be.kcm("kcm_regionandlang") } }
        Rw { title: "Keyboard languages"; Btn { text: "Open"; onClicked: w.page = "input" } }
    }
    Card {
        Rw { title: "Time zone"; Pick { width: 260; options: p.s ? p.s.zones.map(function (z) { return [z, z.replace(/_/g, " ")] }) : []; value: p.s ? p.s.zone : ""; onPicked: w.admin(["timezone", v]) } }
        Rw { title: "Set the clock automatically"; sub: "Uses the internet"; Sw { on: !!p.s && p.s.auto; onToggled: w.admin(["clock", v ? "auto" : "manual"]) } }
        Rw {
            visible: !!p.s && !p.s.auto
            title: "Date and time"
            Fld { id: when; width: 190; text: Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm") }
            Btn { text: "Set"; onClicked: w.admin(["clock", when.text]) }
        }
    }
}
