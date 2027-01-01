import QtGraphicalEffects 1.15
import QtQuick 2.15

Tile {
    id: t

    property bool coloured: true
    readonly property bool vivid: coloured && pl.on && art.status === Image.Ready

    ink: vivid || glass ? "white" : baseInk

    Player {
        id: pl
    }

    Item {
        anchors.fill: parent
        anchors.margins: -15 * t.u
        visible: t.vivid

        Image {
            id: art

            anchors.fill: parent
            source: pl.art
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 320
            visible: false
        }

        FastBlur {
            id: bl

            anchors.fill: parent
            source: art
            radius: 64
            visible: false
        }

        Rectangle {
            id: mk

            anchors.fill: parent
            radius: 24 * t.u
            visible: false
        }

        OpacityMask {
            anchors.fill: parent
            source: bl
            maskSource: mk
        }

        Rectangle {
            anchors.fill: parent
            radius: 24 * t.u
            color: "#59000000"
        }

    }

    Item {
        id: cov

        width: t.wide ? parent.height : 62 * t.u
        height: width
        scale: pl.on && !pl.playing ? 0.9 : 1

        Rectangle {
            anchors.fill: parent
            radius: 14 * t.u

            Text {
                anchors.centerIn: parent
                text: "♫"
                color: "white"
                font.pixelSize: parent.width * 0.45
            }

            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: "#e49182"
                }

                GradientStop {
                    position: 1
                    color: "#b5637b"
                }

            }

        }

        Rectangle {
            id: cm

            anchors.fill: parent
            radius: 14 * t.u
            visible: false
        }

        OpacityMask {
            visible: art.status === Image.Ready
            anchors.fill: parent
            source: art
            maskSource: cm
        }

        Behavior on scale {
            NumberAnimation {
                duration: 320
                easing.type: Easing.OutBack
            }

        }

    }

    Column {
        id: tx

        x: t.wide ? cov.width + 15 * t.u : 0
        y: t.wide ? 4 * t.u : cov.height + 7 * t.u
        width: parent.width - x
        spacing: 1

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: pl.title
            color: t.ink
            font.pixelSize: (t.wide ? 17 : 13) * t.u
            font.weight: Font.Bold
        }

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: pl.artist
            color: t.dim
            font.pixelSize: (t.wide ? 13 : 11) * t.u
        }

    }

    Item {
        visible: t.wide && pl.length > 0
        x: tx.x
        width: tx.width
        y: 54 * t.u
        height: 22 * t.u

        Rectangle {
            id: tr

            width: parent.width
            height: 5 * t.u
            radius: height / 2
            color: t.faint

            Rectangle {
                width: parent.width * Math.min(1, pl.pos / Math.max(1, pl.length))
                height: parent.height
                radius: height / 2
                color: t.ink
            }

        }

        MouseArea {
            anchors.fill: tr
            anchors.margins: -7
            onClicked: pl.seek(Math.max(0, Math.min(1, mouse.x / width)) * pl.length)
        }

        Text {
            y: 8 * t.u
            text: pl.time(pl.pos)
            color: t.dim
            font.pixelSize: 10 * t.u
        }

        Text {
            y: 8 * t.u
            anchors.right: parent.right
            text: "-" + pl.time(pl.length - pl.pos)
            color: t.dim
            font.pixelSize: 10 * t.u
        }

    }

    Row {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: t.wide ? 0 : -4 * t.u
        x: tx.x + (tx.width - width) / 2
        spacing: (t.wide ? 28 : 16) * t.u
        opacity: pl.on ? 1 : 0.35

        Repeater {
            model: ["prev", pl.playing ? "pause" : "play", "next"]

            Item {
                width: (index === 1 ? 32 : 24) * t.u
                height: 34 * t.u
                scale: ma.pressed ? 0.8 : ma.containsMouse ? 1.15 : 1

                Glyph {
                    anchors.centerIn: parent
                    width: parent.width * 0.82
                    height: width
                    name: modelData
                    color: t.ink
                }

                MouseArea {
                    id: ma

                    hoverEnabled: true
                    anchors.fill: parent
                    anchors.margins: -6
                    enabled: pl.on
                    cursorShape: Qt.PointingHandCursor
                    onClicked: index === 0 ? pl.prev() : index === 1 ? pl.toggle() : pl.next()
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: 150
                        easing.type: Easing.OutBack
                    }

                }

            }

        }

    }

}
