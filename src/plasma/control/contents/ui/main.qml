import QtQuick 2.15
import QtQuick.Layouts 1.15
import org.kde.plasma.core 2.0 as PlasmaCore
import org.kde.plasma.plasmoid 2.0

Item {
    id: root

    property var st: ({
        "wifi": false,
        "ssid": "",
        "bt": false,
        "btdev": "",
        "air": false,
        "hot": false,
        "dnd": false,
        "dark": false,
        "night": false,
        "awake": false,
        "vol": 50,
        "mute": false,
        "mic": false,
        "bri": -1,
        "power": "balanced",
        "bat": -1,
        "chg": false,
        "net": ""
    })

    function run(c) {
        ex.connectSource(c);
    }

    function refresh() {
        run("tern-cc state");
    }

    function set(k, v) {
        var s = {
        };
        s[k] = v;
        st = Object.assign({
        }, st, s);
        run("tern-cc set " + k + " " + v);
        again.restart();
    }

    Plasmoid.icon: "tern-control"
    Plasmoid.toolTipMainText: "Control Center"
    Plasmoid.preferredRepresentation: Plasmoid.compactRepresentation

    PlasmaCore.DataSource {
        id: ex

        engine: "executable"
        onNewData: {
            disconnectSource(sourceName);
            var o = data["stdout"];
            if (o && o.charAt(0) === "{") {
                try {
                root.st = Object.assign({
                }, root.st, JSON.parse(o));
            } catch (e) {
            };
            }
        }
    }

    Timer {
        id: again

        interval: 1600
        onTriggered: root.refresh()
    }

    Timer {
        interval: 4000
        repeat: true
        running: plasmoid.expanded
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Plasmoid.compactRepresentation: MouseArea {
        id: c

        property bool was

        hoverEnabled: true
        onPressed: was = plasmoid.expanded
        onClicked: plasmoid.expanded = !was
        Layout.minimumWidth: 34
        Layout.maximumWidth: 40

        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            radius: 8
            color: PlasmaCore.Theme.textColor
            opacity: c.containsMouse || plasmoid.expanded ? 0.12 : 0
        }

        Column {
            anchors.centerIn: parent
            spacing: 2.5

            Repeater {
                model: 2

                Rectangle {
                    width: 17
                    height: 7.5
                    radius: 4
                    color: "transparent"
                    border.width: 1.4
                    border.color: PlasmaCore.Theme.textColor

                    Rectangle {
                        width: 5
                        height: 5
                        radius: 2.5
                        y: 1.25
                        x: index ? 1.5 : 10.5
                        color: PlasmaCore.Theme.textColor
                    }

                }

            }

        }

    }

    Plasmoid.fullRepresentation: Center {
        app: root
    }

}
