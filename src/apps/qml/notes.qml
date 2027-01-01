import QtQuick 2.15
import QtQuick.Controls 2.15
import Tern 1.0

Win {
    id: w

    property var notes: be.all()
    property var cur: notes.length ? notes[0] : null
    property string q: ""

    function flush() {
        if (cur && sv.running) {
            sv.stop();
            save();
        }
    }

    function save() {
        if (!cur)
            return ;

        cur.text = ed.text;
        be.put(cur.id, ed.text, !!cur.pin, cur.color || "");
        notes = be.all();
    }

    function open(n) {
        flush();
        cur = n;
        ed.text = n.text;
        sv.stop();
        ed.forceActiveFocus();
    }

    function add() {
        flush();
        var i = be.put("", "", false, "");
        notes = be.all();
        open(notes.filter(function(n) {
            return n.id === i;
        })[0]);
    }

    function mark(s) {
        var p = ed.text.lastIndexOf("\n", ed.cursorPosition - 1) + 1;
        ed.insert(p, s);
    }

    title: "Notes"
    width: 940
    height: 640
    minimumWidth: 700
    minimumHeight: 440
    Component.onCompleted: {
        if (cur) {
            ed.text = cur.text;
        }
    }
    onClosing: flush()

    Timer {
        id: sv

        interval: 700
        onTriggered: w.save()
    }

    Shortcut {
        sequence: "Ctrl+N"
        onActivated: w.add()
    }

    Rectangle {
        id: side

        width: 290
        height: parent.height
        color: Th.side

        Row {
            x: 14
            y: 14
            spacing: 8

            Fld {
                width: 176
                placeholderText: "Search"
                onTextChanged: w.q = text.toLowerCase()
            }

            Btn {
                primary: true
                text: "New"
                onClicked: w.add()
            }

        }

        ListView {
            anchors.fill: parent
            anchors.topMargin: 64
            anchors.margins: 12
            clip: true
            spacing: 4
            model: w.notes.filter(function(n) {
                return n.text.toLowerCase().indexOf(w.q) >= 0;
            })

            delegate: Rectangle {
                readonly property bool on: !!w.cur && w.cur.id === modelData.id
                readonly property var ln: modelData.text.split("\n").filter(function(s) {
                    return s.trim();
                })

                width: 266
                height: 62
                radius: 6
                color: on ? "#e6b156" : nm.containsMouse ? Th.soft : "transparent"

                Tx {
                    x: 13
                    y: 11
                    width: 240
                    elide: Text.ElideRight
                    wrapMode: Text.NoWrap
                    text: (modelData.pin ? "★ " : "") + (parent.ln[0] || "New note")
                    font.weight: Font.DemiBold
                    color: parent.on ? "#302107" : Th.ink
                }

                Tx {
                    x: 13
                    y: 33
                    width: 240
                    elide: Text.ElideRight
                    wrapMode: Text.NoWrap
                    text: Qt.formatDate(new Date(modelData.at * 1000), "d MMM") + "  " + (parent.ln[1] || "")
                    font.pixelSize: 12
                    color: parent.on ? "#583d0d" : Th.dim
                }

                MouseArea {
                    id: nm

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: w.open(modelData)
                }

            }

        }

    }

    Item {
        anchors.left: side.right
        anchors.right: parent.right
        height: parent.height
        visible: !!w.cur

        Row {
            x: 22
            y: 14
            spacing: 8

            Btn {
                text: "☐ Checklist"
                onClicked: w.mark("☐ ")
            }

            Btn {
                text: "• List"
                onClicked: w.mark("• ")
            }

            Btn {
                text: w.cur && w.cur.pin ? "Unpin" : "Pin"
                onClicked: {
                    w.cur.pin = !w.cur.pin;
                    w.save();
                    w.cur = w.notes.filter(function(n) {
                        return n.id === w.cur.id;
                    })[0];
                }
            }

            Btn {
                danger: true
                text: "Delete"
                onClicked: {
                    sv.stop();
                    be.rm(w.cur.id);
                    w.notes = be.all();
                    w.cur = w.notes[0] || null;
                    ed.text = w.cur ? w.cur.text : "";
                    sv.stop();
                }
            }

        }

        ScrollView {
            anchors.fill: parent
            anchors.topMargin: 60
            anchors.leftMargin: 14
            anchors.rightMargin: 8

            TextArea {
                id: ed

                color: Th.ink
                font.family: "DejaVu Sans Condensed"
                font.pixelSize: 16
                wrapMode: TextEdit.Wrap
                selectByMouse: true
                selectionColor: "#e6b156"
                selectedTextColor: "#222"
                background: null
                placeholderText: "Start typing"
                placeholderTextColor: Th.dim
                onTextChanged: {
                    if (activeFocus) {
                        sv.restart();
                    }
                }
                Keys.onReturnPressed: {
                    var p = text.lastIndexOf("\n", cursorPosition - 1) + 1, l = text.slice(p, cursorPosition);
                    var m = l.indexOf("☐ ") === 0 || l.indexOf("☑ ") === 0 ? "☐ " : l.indexOf("• ") === 0 ? "• " : "";
                    if (m && l.length === 2)
                        remove(p, cursorPosition);
                    else
                        insert(cursorPosition, "\n" + m);
                    sv.restart();
                }

                TapHandler {
                    onTapped: {
                        var p = ed.positionAt(eventPoint.position.x, eventPoint.position.y), c = ed.text.charAt(p), b = p;
                        if (c !== "☐" && c !== "☑") {
                            c = ed.text.charAt(p - 1);
                            b = p - 1;
                        }
                        if (eventPoint.position.x < 34 && (c === "☐" || c === "☑")) {
                            ed.remove(b, b + 1);
                            ed.insert(b, c === "☐" ? "☑" : "☐");
                            sv.restart();
                        }
                    }
                }

            }

        }

    }

    Column {
        visible: !w.cur
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: 145
        spacing: 12

        Ic {
            name: "tern-notes"
            size: 84
            anchors.horizontalCenter: parent.horizontalCenter
        }

        Btn {
            primary: true
            text: "Write your first note"
            onClicked: w.add()
        }

    }

}
