import Qt.labs.platform 1.1 as Labs
import QtQuick 2.15
import org.kde.plasma.core 2.0 as PlasmaCore

Item {
    id: d

    property var place: null
    property var w: null
    property string status: "Loading weather"
    readonly property int code: w ? w.current.weather_code : 2
    readonly property bool day: w ? w.current.is_day === 1 : true
    readonly property string temp: w ? Math.round(w.current.temperature_2m) + "°" : "--°"
    readonly property string kind: icon(code, day)
    readonly property string home: Labs.StandardPaths.writableLocation(Labs.StandardPaths.HomeLocation)

    function label(c) {
        return c === 0 ? (day ? "Sunny" : "Clear") : c < 3 ? "Partly cloudy" : c === 3 ? "Cloudy" : c < 50 ? "Fog" : c < 60 ? "Drizzle" : c < 70 ? "Rain" : c < 80 ? "Snow" : c < 83 ? "Showers" : c < 90 ? "Snow showers" : "Thunderstorm";
    }

    function icon(c, d) {
        return c === 0 ? (d ? "sun" : "moon") : c < 3 ? "part" : c < 50 ? "cloud" : (c >= 70 && c < 80) || c === 85 || c === 86 ? "snow" : c >= 95 ? "storm" : "rain";
    }

    function get(url, ok) {
        var x = new XMLHttpRequest();
        x.onreadystatechange = function() {
            if (x.readyState === 4) {
                try {
                    ok(JSON.parse(x.responseText));
                } catch (e) {
                    ok(null);
                }
            }
        };
        x.open("GET", url);
        x.send();
    }

    function start() {
        get(home + "/.config/tern/weather.json", function(p) {
            if (p && p.lat !== undefined) {
                place = p;
                load();
                return ;
            }
            var tz = (tzs.data["Local"] || {
            })["Timezone"] || "Europe/London";
            var city = tz.split("/").pop().replace(/_/g, " ");
            if (city === "UTC" || city === "Etc")
                city = "London";

            get("https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(city), function(g) {
                if (g && g.results) {
                    place = {
                        "name": g.results[0].name,
                        "lat": g.results[0].latitude,
                        "lon": g.results[0].longitude
                    };
                    load();
                } else {
                    status = "Connect to the internet for weather";
                }
            });
        });
    }

    function load() {
        get("https://api.open-meteo.com/v1/forecast?latitude=" + place.lat + "&longitude=" + place.lon + "&current=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=6" + (Qt.locale().measurementSystem === Locale.ImperialUSSystem ? "&temperature_unit=fahrenheit" : ""), function(r) {
            if (r && r.current)
                w = r;
            else
                status = "Weather is offline";
        });
    }

    Component.onCompleted: start()

    PlasmaCore.DataSource {
        id: tzs

        engine: "time"
        connectedSources: ["Local"]
        interval: 0
    }

    Timer {
        interval: d.w ? 1.2e+06 : 20000
        running: true
        repeat: true
        onTriggered: d.start()
    }

}
