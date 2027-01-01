import QtQuick 2.15
pragma Singleton

QtObject {
    property bool dark: false
    property bool motion: true
    readonly property int t: motion ? 1 : 0
    property color accent: "#2f7d99"
    readonly property color bg: dark ? "#1e2224" : "#f5f7f8"
    readonly property color side: dark ? "#262b2c" : "#ebeff1"
    readonly property color card: dark ? "#2b3133" : "#ffffff"
    readonly property color ink: dark ? "#eef3f5" : "#1f2529"
    readonly property color dim: dark ? "#a1adb1" : "#707e83"
    readonly property color line: dark ? "#14ffffff" : "#121f2529"
    readonly property color soft: dark ? "#17ffffff" : "#0f1f2529"
    readonly property color hover: dark ? "#24ffffff" : "#181f2529"
    readonly property color good: "#40775d"
    readonly property color bad: "#c45b48"
    readonly property color warn: "#c28c2f"
}
