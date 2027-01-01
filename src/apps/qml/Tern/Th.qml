pragma Singleton
import QtQuick 2.15
QtObject {
    property bool dark: false
    property bool motion: true
    readonly property int t: motion ? 1 : 0
    property color accent: "#4f74ff"
    readonly property color bg: dark ? "#1c1e26" : "#f4f5f9"
    readonly property color side: dark ? "#23252f" : "#e9ebf3"
    readonly property color card: dark ? "#282b36" : "#ffffff"
    readonly property color ink: dark ? "#eceff7" : "#1d2230"
    readonly property color dim: dark ? "#9aa3b8" : "#69728a"
    readonly property color line: dark ? "#14ffffff" : "#121d2230"
    readonly property color soft: dark ? "#17ffffff" : "#0f1d2230"
    readonly property color hover: dark ? "#24ffffff" : "#181d2230"
    readonly property color good: "#22a559"; readonly property color bad: "#e8353f"; readonly property color warn: "#e88a16"
}
