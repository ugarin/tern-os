import QtQuick 2.15
import QtQuick.Controls 2.15
import Tern 1.0

Win {
    id: w

    property var places: be.places()
    property var x: null
    property string sel: ""
    property var found: []
    property string err: ""
    readonly property real lo: x ? Math.min.apply(null, x.daily.temperature_2m_min) : 0
    readonly property real hi: x ? Math.max.apply(null, x.daily.temperature_2m_max) : 1
    readonly property int code: x ? x.current.weather_code : 2
    readonly property bool day: x ? x.current.is_day === 1 : true

    function label(c) {
        return c === 0 ? (day ? "Sunny" : "Clear") : c < 3 ? "Partly cloudy" : c === 3 ? "Cloudy" : c < 50 ? "Fog" : c < 60 ? "Drizzle" : c < 70 ? "Rain" : c < 80 ? "Snow" : c < 83 ? "Showers" : c < 90 ? "Snow showers" : "Thunderstorm";
    }

    function icon(c, d) {
        return c === 0 ? (d ? "sun" : "moon") : c < 3 ? "part" : c < 50 ? "cloud" : (c >= 70 && c < 80) || c === 85 || c === 86 ? "snow" : c >= 95 ? "storm" : "rain";
    }

    function show(p) {
        sel = p.name;
        be.get(p.lat, p.lon, p.name);
    }

    title: "Weather"
    width: 1060
    height: 720
    minimumWidth: 860
    minimumHeight: 560
    Component.onCompleted: places.length ? show(places[0]) : be.find(be.guess())

    Connections {
        function onDone(t, r) {
            if (t === "wx") {
                if (r.ok) {
                    w.x = r;
                    w.err = "";
                } else {
                    w.err = "Can't reach the weather service. Check your internet connection.";
                }
            }
            if (t === "find") {
                if (r.length === undefined) {
                    w.err = "Can't reach the weather service. Check your internet connection.";
                    return ;
                }
                if (!w.places.length && r.length) {
                    be.add(r[0].name, r[0].lat, r[0].lon);
                    w.places = be.places();
                    w.show(w.places[0]);
                } else {
                    w.found = r;
                }
            }
        }

        target: be
    }

    Timer {
        interval: 900000
        repeat: true
        running: true
        onTriggered: {
            var p = w.places.filter(function(a) {
                return a.name === w.sel;
            })[0];
            if (p)
                w.show(p);

        }
    }

    Rectangle {
        anchors.fill: parent

        gradient: Gradient {
            GradientStop {
                position: 0
                color: !w.day ? "#253841" : w.code > 48 ? "#6e8693" : w.code > 2 ? "#73a1b8" : "#54a6cf"

                Behavior on color {
                    ColorAnimation {
                        duration: 500
                    }

                }

            }

            GradientStop {
                position: 1
                color: !w.day ? "#101a1f" : w.code > 48 ? "#465862" : w.code > 2 ? "#517a8e" : "#4385a6"

                Behavior on color {
                    ColorAnimation {
                        duration: 500
                    }

                }

            }

        }

    }

    Repeater {
        model: w.x && (w.icon(w.code) === "rain" || w.icon(w.code) === "snow") ? 46 : 0

        Rectangle {
            id: dr

            readonly property bool sn: w.icon(w.code) === "snow"

            x: Math.random() * w.width
            width: sn ? 5 : 1.6
            height: sn ? 5 : 22
            radius: 3
            color: "white"
            opacity: sn ? 0.6 : 0.22

            NumberAnimation on y {
                from: -40 - Math.random() * 400
                to: w.height + 40
                duration: (dr.sn ? 6500 : 900) + Math.random() * (dr.sn ? 4000 : 500)
                loops: Animation.Infinite
                running: w.active
            }

        }

    }

    Rectangle {
        id: side

        width: 250
        height: parent.height
        color: "#26000000"

        Fld {
            id: q

            x: 14
            y: 16
            width: 222
            placeholderText: "Search for a city"
            color: "white"
            placeholderTextColor: "#b0ffffff"
            onAccepted: {
                if (text) {
                    be.find(text);
                }
            }

            background: Rectangle {
                radius: 8
                color: "#33ffffff"
            }

        }

        Column {
            x: 14
            y: 66
            width: 222
            spacing: 8

            Repeater {
                model: w.found

                Rectangle {
                    width: 222
                    height: 50
                    radius: 8
                    color: "#59ffffff"

                    Column {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter

                        T {
                            text: modelData.name
                            font.weight: Font.Bold
                        }

                        T {
                            width: 196
                            elide: Text.ElideRight
                            text: modelData.where
                            font.pixelSize: 11
                        }

                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            be.add(modelData.name, modelData.lat, modelData.lon);
                            w.places = be.places();
                            w.found = [];
                            q.text = "";
                            w.show(modelData);
                        }
                    }

                }

            }

            Repeater {
                model: w.found.length ? [] : w.places

                Rectangle {
                    width: 222
                    height: 56
                    radius: 8
                    color: w.sel === modelData.name ? "#59ffffff" : pm.containsMouse ? "#33ffffff" : "#1fffffff"

                    T {
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: 165
                        elide: Text.ElideRight
                        text: modelData.name
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: pm

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: w.show(modelData)
                    }

                    T {
                        visible: pm.containsMouse || dm.containsMouse
                        x: 194
                        anchors.verticalCenter: parent.verticalCenter
                        text: "×"
                        font.pixelSize: 20

                        MouseArea {
                            id: dm

                            anchors.fill: parent
                            anchors.margins: -8
                            hoverEnabled: true
                            onClicked: {
                                be.drop(modelData.name);
                                w.places = be.places();
                            }
                        }

                    }

                }

            }

        }

    }

    T {
        visible: !w.x
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: 125
        text: w.err || "Loading"
        font.pixelSize: 16
    }

    Flickable {
        visible: !!w.x
        anchors.left: side.right
        anchors.right: parent.right
        height: parent.height
        contentHeight: cc.height + 40
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: cc

            x: 24
            y: 24
            width: parent.width - 48
            spacing: 14

            Column {
                anchors.horizontalCenter: parent.horizontalCenter

                Sky {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 92
                    height: 92
                    live: w.active
                    kind: w.icon(w.code, w.day)
                    day: w.day

                    SequentialAnimation on anchors.horizontalCenterOffset {
                        running: w.active && Th.motion
                        loops: Animation.Infinite

                        NumberAnimation {
                            to: 9
                            duration: 3200
                            easing.type: Easing.InOutSine
                        }

                        NumberAnimation {
                            to: -9
                            duration: 3200
                            easing.type: Easing.InOutSine
                        }

                    }

                }

                T {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: w.x ? w.x.name : ""
                    font.pixelSize: 30
                    font.weight: Font.DemiBold
                }

                T {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: w.x ? Math.round(w.x.current.temperature_2m) + "°" : ""
                    font.pixelSize: 84
                    font.weight: Font.Light
                    onTextChanged: pop.restart()

                    NumberAnimation on scale {
                        id: pop

                        running: false
                        from: 0.8
                        to: 1
                        duration: 360
                        easing.type: Easing.OutBack
                    }

                }

                T {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: w.x ? w.label(w.code) + "    H:" + Math.round(w.x.daily.temperature_2m_max[0]) + "°  L:" + Math.round(w.x.daily.temperature_2m_min[0]) + "°" : ""
                    font.pixelSize: 17
                    font.weight: Font.Medium
                }

            }

            G {
                width: parent.width
                height: 160
                cap: "NEXT 24 HOURS"

                ListView {
                    readonly property int now: {
                        if (!w.x)
                            return 0;

                        var t = w.x.current.time.slice(0, 13), h = w.x.hourly.time;
                        for (var i = 0; i < h.length; i++) if (h[i].slice(0, 13) === t) {
                            return i;
                        }
                        return 0;
                    }

                    anchors.fill: parent
                    orientation: ListView.Horizontal
                    clip: true
                    spacing: 4
                    model: w.x ? 24 : 0

                    delegate: Column {
                        readonly property int i: index + ListView.view.now

                        width: 56
                        spacing: 6

                        T {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: index ? w.x.hourly.time[i].slice(11, 13) : "Now"
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }

                        Sky {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 30
                            height: 30
                            day: w.x.hourly.is_day[i] === 1
                            kind: w.icon(w.x.hourly.weather_code[i], day)
                        }

                        T {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: (w.x.hourly.precipitation_probability[i] || 0) >= 20 ? w.x.hourly.precipitation_probability[i] + "%" : " "
                            color: "#a5d0e6"
                            font.pixelSize: 11
                            font.weight: Font.Bold
                        }

                        T {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Math.round(w.x.hourly.temperature_2m[i]) + "°"
                            font.pixelSize: 16
                            font.weight: Font.DemiBold
                        }

                    }

                }

            }

            Row {
                width: parent.width
                spacing: 14

                G {
                    width: parent.width * 0.54
                    height: 440
                    cap: "10-DAY FORECAST"

                    Column {
                        width: parent.width

                        Repeater {
                            model: w.x ? w.x.daily.time.length : 0

                            Item {
                                width: parent.width
                                height: 39

                                T {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: {
                                        if (!index)
                                            return "Today";

                                        var d = w.x.daily.time[index].split("-");
                                        return Qt.formatDate(new Date(d[0], d[1] - 1, d[2]), "ddd");
                                    }
                                    font.weight: Font.DemiBold
                                }

                                Sky {
                                    x: 62
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 28
                                    height: 28
                                    kind: w.icon(w.x.daily.weather_code[index], true)
                                }

                                T {
                                    x: 98
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 40
                                    horizontalAlignment: Text.AlignRight
                                    text: Math.round(w.x.daily.temperature_2m_min[index]) + "°"
                                    opacity: 0.7
                                }

                                Rectangle {
                                    id: tk

                                    x: 150
                                    width: parent.width - 196
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: 5
                                    radius: 3
                                    color: "#33ffffff"

                                    Rectangle {
                                        readonly property real sp: Math.max(1, w.hi - w.lo)

                                        x: parent.width * (w.x.daily.temperature_2m_min[index] - w.lo) / sp
                                        width: Math.max(6, parent.width * (w.x.daily.temperature_2m_max[index] - w.x.daily.temperature_2m_min[index]) / sp)
                                        height: 5
                                        radius: 3

                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal

                                            GradientStop {
                                                position: 0
                                                color: "#82bab7"
                                            }

                                            GradientStop {
                                                position: 1
                                                color: "#e6b156"
                                            }

                                        }

                                    }

                                }

                                T {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Math.round(w.x.daily.temperature_2m_max[index]) + "°"
                                    font.weight: Font.DemiBold
                                }

                            }

                        }

                    }

                }

                Grid {
                    width: parent.width * 0.46 - 14
                    columns: 2
                    spacing: 14

                    Repeater {
                        model: w.x ? [["FEELS LIKE", Math.round(w.x.current.apparent_temperature) + "°", ""], ["HUMIDITY", w.x.current.relative_humidity_2m + "%", ""], ["WIND", Math.round(w.x.current.wind_speed_10m) + "", "km/h"], ["UV INDEX", Math.round(w.x.daily.uv_index_max[0]) + "", w.x.daily.uv_index_max[0] < 3 ? "Low" : w.x.daily.uv_index_max[0] < 6 ? "Moderate" : "High"], ["SUNRISE, SUNSET", w.x.daily.sunrise[0].slice(11), w.x.daily.sunset[0].slice(11)], ["AIR QUALITY", w.x.aqi === null ? "–" : Math.round(w.x.aqi) + "", w.x.aqi === null ? "" : w.x.aqi <= 20 ? "Good" : w.x.aqi <= 40 ? "Fair" : w.x.aqi <= 60 ? "Moderate" : "Poor"]] : []

                        G {
                            width: (parent.width - 14) / 2
                            height: 137
                            cap: modelData[0]

                            Column {
                                T {
                                    text: modelData[1]
                                    font.pixelSize: 32
                                    font.weight: Font.Medium
                                }

                                T {
                                    text: modelData[2]
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                    opacity: 0.85
                                }

                            }

                        }

                    }

                }

            }

            T {
                text: "Weather data by Open-Meteo.com"
                font.pixelSize: 11
                opacity: 0.6
            }

        }

        ScrollBar.vertical: Scroll {
            }

    }

    component G: Rectangle {
        default property alias dd: gi.data
        property string cap

        radius: 8
        color: "#26ffffff"
        border.width: 1
        border.color: "#33ffffff"

        Text {
            x: 16
            y: 12
            text: parent.cap
            color: "#c8ffffff"
            font.family: "DejaVu Sans Condensed"
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }

        Item {
            id: gi

            x: 16
            y: 34
            width: parent.width - 32
            height: parent.height - 46
        }

    }

    component T: Text {
        color: "white"
        font.family: "DejaVu Sans Condensed"
        font.pixelSize: 14
    }

}
