import QtLocation 5.15
import QtPositioning 5.15
import QtQuick 2.15
import QtQuick.Controls 2.15
import Tern 1.0

Win {
    id: w

    property var res: []
    property var place: null
    property var from: null
    property var to: null
    property var rt: null
    property string how: "car"
    property string pick: ""
    property bool busy: false
    property var saved: be.saved()
    readonly property var h: be.home()

    function km(m) {
        return m < 1000 ? Math.round(m / 10) * 10 + " m" : (m / 1000).toFixed(m < 10000 ? 1 : 0) + " km";
    }

    function mins(s) {
        var m = Math.max(1, Math.round(s / 60));
        return m < 60 ? m + " min" : Math.floor(m / 60) + " h " + m % 60 + " min";
    }

    function go(p) {
        place = p;
        res = [];
        map.center = QtPositioning.coordinate(p.lat, p.lon);
        map.zoomLevel = p.box ? Math.max(5, Math.min(17, Math.log(360 / Math.max(0.002, Math.abs(p.box[3] - p.box[2]))) / Math.LN2 + 1)) : 15;
    }

    function route() {
        if (from && to) {
            busy = true;
            be.route(from.lat, from.lon, to.lat, to.lon, how);
        }
    }

    title: "Maps"
    width: 1120
    height: 740
    minimumWidth: 860
    minimumHeight: 560

    Connections {
        function onDone(t, r) {
            w.busy = false;
            if (r.ok === false) {
                toast.show("Can't reach the map service. Check your internet connection.", false);
                return ;
            }
            if (t === "find") {
                if (!r.r.length)
                    toast.show("Nothing found with that name.", false);

                if (w.pick) {
                    if (r.r.length) {
                        w[w.pick] = r.r[0];
                        w.pick = "";
                        w.route();
                    }
                } else {
                    w.res = r.r;
                    if (r.r.length === 1)
                        w.go(r.r[0]);

                }
            }
            if (t === "what")
                w.place = r;

            if (t === "route") {
                w.rt = r;
                line.path = r.path.map(function(p) {
                    return QtPositioning.coordinate(p[0], p[1]);
                });
                map.fitViewportToMapItems([line]);
                map.zoomLevel -= 0.5;
            }
        }

        target: be
    }

    Map {
        id: map

        anchors.fill: parent
        copyrightsVisible: false
        center: QtPositioning.coordinate(w.h.lat, w.h.lon)
        zoomLevel: 12
        minimumZoomLevel: 2
        maximumZoomLevel: 19
        activeMapType: supportedMapTypes[supportedMapTypes.length - 1]

        MapPolyline {
            id: line

            visible: !!w.rt
            line.width: 7
            line.color: Th.accent
            opacity: 0.85
        }

        Pin {
            visible: !!w.place && !w.rt
            coordinate: w.place ? QtPositioning.coordinate(w.place.lat, w.place.lon) : QtPositioning.coordinate()
        }

        Pin {
            visible: !!w.rt
            col: "#508f72"
            coordinate: w.from ? QtPositioning.coordinate(w.from.lat, w.from.lon) : QtPositioning.coordinate()
        }

        Pin {
            visible: !!w.rt
            coordinate: w.to ? QtPositioning.coordinate(w.to.lat, w.to.lon) : QtPositioning.coordinate()
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            onPressAndHold: {
                var c = map.toCoordinate(Qt.point(mouse.x, mouse.y));
                w.rt = null;
                be.what(c.latitude, c.longitude);
            }
            onDoubleClicked: {
                map.center = map.toCoordinate(Qt.point(mouse.x, mouse.y));
                map.zoomLevel++;
            }
        }

        plugin: Plugin {
            name: "osm"

            PluginParameter {
                name: "osm.useragent"
                value: be.ua
            }

            PluginParameter {
                name: "osm.mapping.providersrepository.disabled"
                value: true
            }

            PluginParameter {
                name: "osm.mapping.custom.host"
                value: be.tiles
            }

            PluginParameter {
                name: "osm.mapping.custom.mapcopyright"
                value: "OpenStreetMap contributors"
            }

            PluginParameter {
                name: "osm.mapping.cache.disk.size"
                value: 2e+08
            }

        }

        Behavior on zoomLevel {
            NumberAnimation {
                duration: 180
            }

        }

        component Pin: MapQuickItem {
            id: pin

            property color col: "#db705d"

            anchorPoint.x: 15
            anchorPoint.y: 38

            sourceItem: Item {
                width: 30
                height: 38

                Rectangle {
                    x: 9
                    y: 20
                    width: 12
                    height: 12
                    rotation: 45
                    color: pin.col
                }

                Rectangle {
                    width: 30
                    height: 30
                    radius: 15
                    color: pin.col
                    border.width: 3
                    border.color: "white"

                    Rectangle {
                        anchors.centerIn: parent
                        width: 8
                        height: 8
                        radius: 4
                        color: "white"
                    }

                }

            }

        }

    }

    Rectangle {
        x: 16
        y: 16
        width: 330
        height: Math.min(parent.height - 32, pc.height + 28)
        radius: 22
        color: Th.dark ? "#f2292f31" : "#f5ffffff"
        border.width: 1
        border.color: Th.line
        clip: true

        Column {
            id: pc

            x: 14
            y: 14
            width: 302
            spacing: 10

            Fld {
                id: q

                width: parent.width
                placeholderText: "Search places and addresses"
                onAccepted: {
                    if (text) {
                        w.busy = true;
                        w.pick = "";
                        be.find(text);
                    }
                }
            }

            Spin {
                visible: w.busy
                anchors.horizontalCenter: parent.horizontalCenter
            }

            Repeater {
                model: w.res

                Rectangle {
                    width: 302
                    height: 52
                    radius: 12
                    color: rm.containsMouse ? Th.soft : "transparent"

                    Column {
                        x: 10
                        width: 282
                        anchors.verticalCenter: parent.verticalCenter

                        Tx {
                            width: parent.width
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                            text: modelData.name
                            font.weight: Font.DemiBold
                        }

                        Tx {
                            width: parent.width
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                            text: modelData.where
                            color: Th.dim
                            font.pixelSize: 11
                        }

                    }

                    MouseArea {
                        id: rm

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: w.go(modelData)
                    }

                }

            }

            Column {
                visible: !!w.place && !w.rt && !w.res.length
                width: parent.width
                spacing: 10

                Tx {
                    width: parent.width
                    text: w.place ? w.place.name : ""
                    font.pixelSize: 20
                    font.weight: Font.Bold
                }

                Tx {
                    width: parent.width
                    text: w.place ? w.place.where || "" : ""
                    color: Th.dim
                    font.pixelSize: 12
                }

                Row {
                    spacing: 8

                    Btn {
                        primary: true
                        text: "Directions"
                        onClicked: {
                            w.to = w.place;
                            if (!w.from)
                                w.from = w.h.name ? w.h : null;

                            if (w.from)
                                w.route();
                            else
                                ff.forceActiveFocus();
                        }
                    }

                    Btn {
                        readonly property bool on: !!w.place && w.saved.some(function(s) {
                            return s.name === w.place.name;
                        })

                        text: on ? "Saved" : "Save"
                        onClicked: {
                            be.star(w.place.name, w.place.lat, w.place.lon, !on);
                            w.saved = be.saved();
                        }
                    }

                }

            }

            Column {
                visible: !!w.to
                width: parent.width
                spacing: 8

                Fld {
                    id: ff

                    width: parent.width
                    text: w.from ? w.from.name : ""
                    placeholderText: "From"
                    onAccepted: {
                        w.pick = "from";
                        be.find(text);
                    }
                }

                Fld {
                    width: parent.width
                    text: w.to ? w.to.name : ""
                    placeholderText: "To"
                    onAccepted: {
                        w.pick = "to";
                        be.find(text);
                    }
                }

                Row {
                    spacing: 8

                    Seg {
                        options: [["car", "Drive"], ["bike", "Cycle"], ["foot", "Walk"]]
                        value: w.how
                        onPicked: {
                            w.how = v;
                            w.route();
                        }
                    }

                    Btn {
                        text: "Close"
                        onClicked: {
                            w.rt = null;
                            w.to = null;
                        }
                    }

                }

                Tx {
                    visible: !!w.rt
                    text: w.rt ? w.mins(w.rt.time) + "  ·  " + w.km(w.rt.dist) : ""
                    font.pixelSize: 20
                    font.weight: Font.Bold
                }

                ListView {
                    visible: !!w.rt
                    width: parent.width
                    height: Math.min(contentHeight, w.height - 330)
                    clip: true
                    model: w.rt ? w.rt.steps : []

                    delegate: Item {
                        width: 302
                        height: st.height + 14

                        Tx {
                            id: st

                            y: 7
                            width: 230
                            text: modelData.t
                            font.pixelSize: 13
                        }

                        Tx {
                            anchors.right: parent.right
                            y: 7
                            text: modelData.d ? w.km(modelData.d) : ""
                            color: Th.dim
                            font.pixelSize: 12
                        }

                    }

                }

            }

            Column {
                visible: !w.place && !w.res.length && !w.to
                width: parent.width
                spacing: 4

                Tx {
                    visible: w.saved.length > 0
                    text: "Saved"
                    font.weight: Font.Bold
                }

                Repeater {
                    model: w.saved

                    Rw {
                        title: modelData.name

                        Btn {
                            text: "Go"
                            onClicked: w.go(modelData)
                        }

                    }

                }

                Tx {
                    width: parent.width
                    text: "Hold the mouse anywhere on the map to see what's there."
                    color: Th.dim
                    font.pixelSize: 12
                }

            }

        }

    }

    Column {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 18
        anchors.bottomMargin: 34
        spacing: 8

        Repeater {
            model: ["+", "−"]

            Rectangle {
                width: 42
                height: 42
                radius: 14
                color: zm.containsMouse ? Th.side : Th.card
                border.width: 1
                border.color: Th.line

                Tx {
                    anchors.centerIn: parent
                    text: modelData
                    font.pixelSize: 22
                }

                MouseArea {
                    id: zm

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: map.zoomLevel += index ? -1 : 1
                }

            }

        }

    }

    Rectangle {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: cr.implicitWidth + 14
        height: 20
        color: "#ccffffff"

        Text {
            id: cr

            anchors.centerIn: parent
            text: "© OpenStreetMap contributors"
            font.pixelSize: 11
            color: "#333"

            MouseArea {
                anchors.fill: parent
                onClicked: be.open("https://www.openstreetmap.org/copyright")
            }

        }

    }

    Toast {
        id: toast
    }

}
