import QtQuick 2.15
import org.kde.plasma.core 2.0 as PlasmaCore
Tile {
    id: t
    WeatherData { id: wd }
    readonly property var place: wd.place
    readonly property var w: wd.w
    readonly property string state_: wd.status
    readonly property int code: wd.code
    readonly property bool day: wd.day
    signal clicked()
    c1: glass ? Qt.rgba(1,1,1,.20) : !day ? "#26336b" : code > 48 ? "#7f94b5" : code > 2 ? "#6f9fd8" : "#3fa2ff"
    c2: glass ? Qt.rgba(1,1,1,.12) : !day ? "#0e1536" : code > 48 ? "#4d6285" : code > 2 ? "#4a78bd" : "#2368ea"
    ink: "white"
    Text { visible: !t.w; anchors.centerIn: parent; width: parent.width; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; text: t.state_; color: t.dim; font.pixelSize: 13*t.u }
    Item { visible: !!t.w; width: 130*t.u; height: parent.height
        Text { id: pl; text: t.place ? t.place.name : ""; color: "white"; font.pixelSize: 15*t.u; font.weight: Font.DemiBold; elide: Text.ElideRight; width: parent.width }
        Text { anchors.top: pl.bottom; anchors.topMargin: -4*t.u; text: t.w ? Math.round(t.w.current.temperature_2m) + "°" : ""; color: "white"; font.pixelSize: 46*t.u; font.weight: Font.Light }
        Column { anchors.bottom: parent.bottom; width: parent.width
            Sky { day: t.day; width: 24*t.u; height: width; kind: wd.icon(t.code, t.day) }
            Text { text: wd.label(t.code); color: "white"; font.pixelSize: 12*t.u; font.weight: Font.DemiBold }
            Text { text: t.w ? "H:" + Math.round(t.w.daily.temperature_2m_max[0]) + "°  L:" + Math.round(t.w.daily.temperature_2m_min[0]) + "°" : ""; color: "white"; opacity: .85; font.pixelSize: 12*t.u } } }
    Row { visible: t.wide && !!t.w; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 6*t.u
        Repeater { model: t.w ? 5 : 0; Column { spacing: 7*t.u; width: 30*t.u
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: { var d = t.w.daily.time[index+1].split("-"); return Qt.formatDate(new Date(d[0], d[1]-1, d[2]), "ddd") } color: "white"; opacity: .8; font.pixelSize: 11*t.u; font.weight: Font.DemiBold }
            Sky { anchors.horizontalCenter: parent.horizontalCenter; width: 24*t.u; height: width; kind: wd.icon(t.w.daily.weather_code[index+1], true) }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(t.w.daily.temperature_2m_max[index+1]) + "°"; color: "white"; font.pixelSize: 13*t.u; font.weight: Font.DemiBold }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(t.w.daily.temperature_2m_min[index+1]) + "°"; color: "white"; opacity: .65; font.pixelSize: 12*t.u } } } }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: t.clicked() }
}
