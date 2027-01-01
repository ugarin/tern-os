import QtQuick 2.15
import QtQuick.Layouts 1.15
import org.kde.plasma.core 2.0 as PlasmaCore

MouseArea {
    id: m

    readonly property bool tall: height > 40

    implicitWidth: r.implicitWidth + 14
    Layout.minimumWidth: implicitWidth
    Layout.maximumWidth: implicitWidth
    Layout.preferredWidth: implicitWidth
    hoverEnabled: true

    WeatherData {
        id: wd
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: 8
        color: PlasmaCore.Theme.textColor
        opacity: m.containsMouse ? 0.1 : 0
    }

    Row {
        id: r

        anchors.centerIn: parent
        spacing: 5

        Sky {
            anchors.verticalCenter: parent.verticalCenter
            width: m.tall ? 28 : 19
            height: width
            kind: wd.kind
            day: wd.day

            Rectangle {
                z: -1
                anchors.centerIn: parent
                width: parent.width + 5
                height: width
                radius: width * 0.3

                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: wd.day ? "#60acd2" : "#415b69"
                    }

                    GradientStop {
                        position: 1
                        color: wd.day ? "#4693b9" : "#1d2d36"
                    }

                }

            }

        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 3

            Text {
                text: wd.temp
                color: PlasmaCore.Theme.textColor
                font.pixelSize: m.tall ? 14 : 13
                font.weight: Font.DemiBold
            }

            Text {
                visible: m.tall
                text: wd.w ? wd.label(wd.code) : "Weather"
                color: PlasmaCore.Theme.textColor
                opacity: 0.65
                font.pixelSize: 11
            }

        }

    }

}
