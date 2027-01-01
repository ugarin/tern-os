import QtQuick 2.15
import QtQuick.Layouts 1.15
import org.kde.plasma.core 2.0 as PlasmaCore

Item {
    id: m

    readonly property bool tall: height > 40

    signal open()

    visible: width > 1
    implicitWidth: pl.on ? r.implicitWidth + 16 : 0
    Layout.minimumWidth: implicitWidth
    Layout.maximumWidth: implicitWidth
    Layout.preferredWidth: implicitWidth

    Player {
        id: pl
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: 9
        color: PlasmaCore.Theme.textColor
        opacity: hm.containsMouse ? 0.1 : 0.05
    }

    MouseArea {
        id: hm

        anchors.fill: parent
        hoverEnabled: true
        onClicked: m.open()
    }

    Row {
        id: r

        anchors.centerIn: parent
        spacing: 7
        opacity: pl.on ? 1 : 0

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: m.tall ? 34 : 20
            height: width
            radius: width * 0.22
            clip: true

            Text {
                anchors.centerIn: parent
                text: "♫"
                color: "white"
                font.pixelSize: parent.width * 0.55
            }

            Image {
                anchors.fill: parent
                source: pl.art
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 80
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

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(150, Math.max(t1.implicitWidth, t2.visible ? t2.implicitWidth : 0))

            Text {
                id: t1

                width: parent.width
                elide: Text.ElideRight
                text: pl.title
                color: PlasmaCore.Theme.textColor
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }

            Text {
                id: t2

                visible: m.tall
                width: parent.width
                elide: Text.ElideRight
                text: pl.artist
                color: PlasmaCore.Theme.textColor
                opacity: 0.65
                font.pixelSize: 11
            }

        }

        Repeater {
            model: [pl.playing ? "pause" : "play", "next"]

            Item {
                anchors.verticalCenter: parent.verticalCenter
                width: 18
                height: 22

                Glyph {
                    anchors.centerIn: parent
                    width: 13
                    height: 13
                    name: modelData
                    color: PlasmaCore.Theme.textColor
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: index === 0 ? pl.toggle() : pl.next()
                }

            }

        }

    }

    Behavior on implicitWidth {
        NumberAnimation {
            duration: 220
            easing.type: Easing.OutCubic
        }

    }

}
