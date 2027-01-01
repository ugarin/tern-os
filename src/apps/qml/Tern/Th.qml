pragma Singleton
import QtQuick 2.15

// Colours and shapes shared by every Tern app
QtObject {
    property bool dark: false
    property bool motion: true
    readonly property int t: motion ? 1 : 0
    property color accent: "#2b7cd3"
    readonly property string face: "DejaVu Sans Condensed"

    readonly property color bg: dark ? "#2b2e31" : "#ececec"
    readonly property color stripe: dark ? "#0affffff" : "#59ffffff"
    readonly property color side: dark ? "#33373b" : "#dde4ec"
    readonly property color card: dark ? "#383c40" : "#fbfbfb"
    readonly property color ink: dark ? "#f0f2f4" : "#141414"
    readonly property color dim: dark ? "#a9b0b6" : "#5f6568"
    readonly property color line: dark ? "#66000000" : "#33000000"
    readonly property color edge: dark ? "#17191b" : "#8a949c"
    readonly property color soft: dark ? "#14ffffff" : "#0d000000"
    readonly property color hover: dark ? "#26ffffff" : "#1a2b7cd3"
    readonly property color well: dark ? "#1f2123" : "#ffffff"

    // gel: what buttons, tabs and switches are made of
    readonly property color gelTop: dark ? "#6a7177" : "#ffffff"
    readonly property color gelMid: dark ? "#4a5056" : "#e9edf0"
    readonly property color gelLow: dark ? "#3a3f44" : "#d3dae0"
    readonly property color gelEnd: dark ? "#555c63" : "#f6f9fb"

    readonly property color good: "#3a9a3f"
    readonly property color bad: "#cf2a27"
    readonly property color warn: "#e0861a"
}
