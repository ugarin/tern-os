import QtQuick 2.15
import Tern 1.0

// Daily limits for everyone who is not an administrator
Card {
    id: c
    property var w
    property var limits: be.screenTime()
    property string open: ""
    readonly property var people: w.users.filter(function (u) { return !u.admin })
    readonly property var amounts: [[0, "Not at all"], [30, "30 minutes"], [60, "1 hour"], [90, "1½ hours"], [120, "2 hours"], [180, "3 hours"], [240, "4 hours"], [360, "6 hours"], [1440, "No limit"]]
    function hours(from, to) { var a = []; for (var i = from; i <= to; i++) a.push([i, (i < 10 ? "0" : "") + i + ":00"]); return a }
    function describe(l) { return !l ? "No limits" : "School days " + label(l.weekday) + ", weekends " + label(l.weekend) + ", from " + l.start + ":00 to " + l.end + ":00" }
    function label(n) { return (amounts.find(function (a) { return a[0] === n }) || [0, n + " minutes"])[1].toLowerCase() }

    Connections {
        target: be
        function onDone(tag, r) {
            if (tag !== "screen-time") return
            toast.show(r.msg, r.ok)
            c.limits = be.screenTime()
            if (r.ok) c.open = ""
        }
    }
    Tx { text: "Screen time"; font.weight: Font.Bold }
    Tx { width: parent.width; color: Th.dim; font.pixelSize: 13; text: c.people.length ? "When the time is up, they get a warning and are then signed out." : "Add a standard account for a child and you can set daily limits here." }
    Repeater {
        model: c.people
        Column {
            id: one
            readonly property var l: c.limits[modelData.name]
            width: parent.width
            spacing: 10
            Rw {
                title: modelData.full
                sub: c.describe(one.l)
                Btn { visible: !!one.l; text: "Give 30 more minutes"; onClicked: w.admin(["extra-time", modelData.name, "30"]) }
                Btn { text: c.open === modelData.name ? "Close" : "Limits"; onClicked: c.open = c.open === modelData.name ? "" : modelData.name }
            }
            Column {
                visible: c.open === modelData.name
                x: 16
                width: parent.width - 16
                spacing: 6
                Rw { title: "School days"; Pick { id: wd; options: c.amounts; value: one.l ? one.l.weekday : 120; onPicked: value = v } }
                Rw { title: "Weekends"; Pick { id: we; options: c.amounts; value: one.l ? one.l.weekend : 180; onPicked: value = v } }
                Rw { title: "Not before"; Pick { id: st; options: c.hours(0, 23); value: one.l ? one.l.start : 8; onPicked: value = v } }
                Rw { title: "Not after"; Pick { id: en; options: c.hours(1, 24); value: one.l ? one.l.end : 21; onPicked: value = v } }
                Row {
                    spacing: 8
                    Btn { text: "Save limits"; primary: true; onClicked: be.setScreenTime(modelData.name, wd.value, we.value, st.value, en.value) }
                    Btn { visible: !!one.l; text: "Remove limits"; onClicked: be.setScreenTime(modelData.name, -1, 0, 0, 24) }
                }
            }
        }
    }
}
