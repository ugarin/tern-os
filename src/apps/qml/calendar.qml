import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Dialogs 1.3
import Tern 1.0

Win {
    id: w

    property var ev: be.all()
    property date now: new Date()
    property int y: now.getFullYear()
    property int m: now.getMonth()
    property date sel: now
    property var ed: null
    readonly property int first: Qt.locale().firstDayOfWeek % 7
    readonly property int off: (new Date(y, m, 1).getDay() - first + 7) % 7

    function iso(d) {
        return Qt.formatDate(d, "yyyy-MM-dd");
    }

    function p2(n) {
        return ("0" + n).slice(-2);
    }

    function on(d) {
        var s = iso(d);
        return ev.filter(function(e) {
            if (e.kind === "todo" && !e.date)
                return false;

            if (e.date === s)
                return true;

            if (s < e.date)
                return false;

            var a = e.date.split("-"), d0 = new Date(a[0], a[1] - 1, a[2]);
            return e.repeat === "day" || e.repeat === "week" && d.getDay() === d0.getDay() || e.repeat === "month" && d.getDate() === d0.getDate() || e.repeat === "year" && d.getDate() === d0.getDate() && d.getMonth() === d0.getMonth();
        }).sort(function(a, b) {
            return (a.time || "") < (b.time || "") ? -1 : 1;
        });
    }

    function step(n) {
        var d = new Date(y, m + n, 1);
        y = d.getFullYear();
        m = d.getMonth();
    }

    function edit(e) {
        ed = e;
        tt.text = e.title || "";
        tm.text = e.time || "";
        dd.text = e.date;
        tt.forceActiveFocus();
    }

    function fresh(kind) {
        edit({
            "title": "",
            "date": iso(sel),
            "time": "",
            "color": "#2f7d99",
            "repeat": "none",
            "kind": kind,
            "remind": 10
        });
    }

    title: "Calendar"
    width: 1100
    height: 740
    minimumWidth: 900
    minimumHeight: 600

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: w.now = new Date()
    }

    Item {
        x: 24
        y: 20
        width: parent.width - 24 - 330
        height: parent.height - 40

        Row {
            id: hd

            width: parent.width
            spacing: 10
            height: 44

            Tx {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 300
                text: Qt.formatDate(new Date(w.y, w.m, 1), "MMMM yyyy")
                font.pixelSize: 28
                font.weight: Font.Bold
            }

            Btn {
                text: "‹"
                onClicked: w.step(-1)
            }

            Btn {
                text: "Today"
                onClicked: {
                    w.y = w.now.getFullYear();
                    w.m = w.now.getMonth();
                    w.sel = w.now;
                }
            }

            Btn {
                text: "›"
                onClicked: w.step(1)
            }

            Btn {
                text: "Import"
                onClicked: fd.open()
            }

        }

        Row {
            id: dn

            anchors.top: hd.bottom
            anchors.topMargin: 10

            Repeater {
                model: 7

                Tx {
                    width: grid.width / 7
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.locale().dayName((index + w.first) % 7, Locale.ShortFormat)
                    color: Th.dim
                    font.pixelSize: 12
                    font.weight: Font.Bold
                }

            }

        }

        Grid {
            id: grid

            anchors.top: dn.bottom
            anchors.topMargin: 6
            anchors.bottom: parent.bottom
            width: parent.width
            columns: 7

            Repeater {
                model: 42

                Rectangle {
                    id: cell

                    readonly property date d: new Date(w.y, w.m, index - w.off + 1)
                    readonly property bool inM: d.getMonth() === w.m
                    readonly property bool tdy: w.iso(d) === w.iso(w.now)
                    readonly property bool sl: w.iso(d) === w.iso(w.sel)
                    readonly property var es: (w.ev, w.on(d))

                    width: grid.width / 7
                    height: grid.height / 6
                    color: "transparent"

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: 13
                        color: cell.sl ? Qt.rgba(Th.accent.r, Th.accent.g, Th.accent.b, 0.14) : cm.containsMouse ? Th.soft : Th.card
                        opacity: cell.inM ? 1 : 0.45
                        border.width: cell.sl ? 2 : 1
                        border.color: cell.sl ? Th.accent : Th.line

                        Rectangle {
                            x: 7
                            y: 6
                            width: 26
                            height: 26
                            radius: 13
                            color: cell.tdy ? "#dd7764" : "transparent"

                            Tx {
                                anchors.centerIn: parent
                                text: cell.d.getDate()
                                color: cell.tdy ? "white" : Th.ink
                                font.pixelSize: 13
                                font.weight: cell.tdy ? Font.Bold : Font.Medium
                            }

                        }

                        Column {
                            x: 6
                            y: 36
                            width: parent.width - 12
                            spacing: 2
                            clip: true
                            height: parent.height - 40

                            Repeater {
                                model: cell.es.slice(0, 3)

                                Rectangle {
                                    property color ec: modelData.color || "#2f7d99"

                                    width: parent.width
                                    height: 17
                                    radius: 5
                                    color: Qt.rgba(ec.r, ec.g, ec.b, 0.2)

                                    Rectangle {
                                        width: 3
                                        height: parent.height
                                        radius: 1.5
                                        color: parent.ec
                                    }

                                    Tx {
                                        x: 7
                                        width: parent.width - 9
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.title
                                        elide: Text.ElideRight
                                        wrapMode: Text.NoWrap
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                    }

                                }

                            }

                        }

                    }

                    MouseArea {
                        id: cm

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            w.sel = cell.d;
                            if (!cell.inM) {
                                w.y = cell.d.getFullYear();
                                w.m = cell.d.getMonth();
                            }
                        }
                        onDoubleClicked: {
                            w.sel = cell.d;
                            w.fresh("event");
                        }
                    }

                }

            }

        }

    }

    Rectangle {
        anchors.right: parent.right
        width: 306
        height: parent.height
        color: Th.side

        Column {
            x: 20
            y: 22
            width: 266
            spacing: 10

            Tx {
                text: Qt.formatDate(w.sel, "dddd")
                color: "#dd7764"
                font.weight: Font.Bold
            }

            Tx {
                text: Qt.formatDate(w.sel, "d MMMM")
                font.pixelSize: 26
                font.weight: Font.Bold
            }

            Row {
                spacing: 8

                Btn {
                    primary: true
                    text: "Add event"
                    onClicked: w.fresh("event")
                }

                Btn {
                    text: "Add reminder"
                    onClicked: w.fresh("todo")
                }

            }

            Repeater {
                model: (w.ev, w.on(w.sel))

                Rectangle {
                    width: 266
                    height: 58
                    radius: 14
                    color: em.containsMouse ? Th.hover : Th.card

                    Rectangle {
                        visible: modelData.kind !== "todo"
                        x: 11
                        y: 13
                        width: 4
                        height: 32
                        radius: 2
                        color: modelData.color
                    }

                    Rectangle {
                        visible: modelData.kind === "todo"
                        x: 11
                        anchors.verticalCenter: parent.verticalCenter
                        width: 22
                        height: 22
                        radius: 11
                        border.width: 2
                        border.color: modelData.color
                        color: modelData.done ? modelData.color : "transparent"

                        Tx {
                            visible: !!modelData.done
                            anchors.centerIn: parent
                            text: "✓"
                            color: "white"
                            font.pixelSize: 13
                            font.weight: Font.Bold
                        }

                    }

                    Column {
                        x: modelData.kind === "todo" ? 43 : 25
                        width: 230 - x
                        anchors.verticalCenter: parent.verticalCenter

                        Tx {
                            width: parent.width
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                            text: modelData.title
                            font.weight: Font.DemiBold
                            font.strikeout: !!modelData.done
                        }

                        Tx {
                            text: (modelData.time || "All day") + (modelData.repeat && modelData.repeat !== "none" ? ", every " + modelData.repeat : "")
                            color: Th.dim
                            font.pixelSize: 12
                        }

                    }

                    MouseArea {
                        id: em

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (modelData.kind === "todo" && mouse.x < 40) {
                                be.put(Object.assign({
                                }, modelData, {
                                    "done": !modelData.done
                                }));
                                w.ev = be.all();
                            } else {
                                w.edit(modelData);
                            }
                        }
                    }

                }

            }

            Tx {
                visible: (w.ev, w.on(w.sel)).length === 0
                text: "Nothing planned."
                color: Th.dim
            }

        }

    }

    Rectangle {
        visible: !!w.ed
        anchors.fill: parent
        color: "#80000000"

        MouseArea {
            anchors.fill: parent
            onClicked: w.ed = null
        }

        Rectangle {
            anchors.centerIn: parent
            width: 430
            height: ec2.height + 48
            radius: 22
            color: Th.bg

            MouseArea {
                anchors.fill: parent
            }

            Column {
                id: ec2

                x: 24
                y: 24
                width: 382
                spacing: 12

                Fld {
                    id: tt

                    width: parent.width
                    placeholderText: w.ed && w.ed.kind === "todo" ? "Remind me to…" : "Event name"
                    font.pixelSize: 17
                }

                Row {
                    spacing: 8

                    Fld {
                        id: dd

                        width: 187
                        placeholderText: "2027-01-31"
                    }

                    Fld {
                        id: tm

                        width: 187
                        placeholderText: "Time, like 14:30"
                    }

                }

                Row {
                    spacing: 10

                    Repeater {
                        model: ["#2f7d99", "#c2788e", "#ca6957", "#dd7764", "#d0942c", "#3e775c", "#377f7a"]

                        Rectangle {
                            width: 28
                            height: 28
                            radius: 14
                            color: modelData

                            Rectangle {
                                visible: !!w.ed && w.ed.color === modelData
                                anchors.centerIn: parent
                                width: 10
                                height: 10
                                radius: 5
                                color: "white"
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: w.ed = Object.assign({
                                }, w.ed, {
                                    "color": modelData
                                })
                            }

                        }

                    }

                }

                Seg {
                    options: [["none", "Once"], ["day", "Daily"], ["week", "Weekly"], ["month", "Monthly"], ["year", "Yearly"]]
                    value: w.ed ? w.ed.repeat || "none" : "none"
                    onPicked: w.ed = Object.assign({
                    }, w.ed, {
                        "repeat": v
                    })
                }

                Seg {
                    options: [["-1", "No alert"], ["0", "On time"], ["10", "10 min"], ["60", "1 hour"]]
                    value: w.ed ? String(w.ed.remind === undefined ? 10 : w.ed.remind) : "10"
                    onPicked: w.ed = Object.assign({
                    }, w.ed, {
                        "remind": parseInt(v)
                    })
                }

                Row {
                    spacing: 8

                    Btn {
                        primary: true
                        text: "Save"
                        enabled: tt.text.length > 0
                        onClicked: {
                            if (be.put(Object.assign({
                            }, w.ed, {
                                "title": tt.text,
                                "date": dd.text,
                                "time": tm.text.length === 4 && tm.text[1] === ":" ? "0" + tm.text : tm.text
                            }))) {
                                w.ev = be.all();
                                w.ed = null;
                            } else {
                                toast.show("Check the date and time. Use 2027-01-31 and 14:30.", false);
                            }
                        }
                    }

                    Btn {
                        text: "Cancel"
                        onClicked: w.ed = null
                    }

                    Btn {
                        visible: !!w.ed && !!w.ed.id
                        danger: true
                        text: "Delete"
                        onClicked: {
                            be.rm(w.ed.id);
                            w.ev = be.all();
                            w.ed = null;
                        }
                    }

                }

            }

        }

    }

    FileDialog {
        id: fd

        title: "Choose a calendar file"
        nameFilters: ["Calendar files (*.ics)"]
        onAccepted: {
            toast.show(be.importIcs(String(fileUrl)) + " events added");
            w.ev = be.all();
        }
    }

    Toast {
        id: toast
    }

}
