pragma Singleton
import QtQuick

QtObject {
    readonly property color base:       "#11111b"
    readonly property color surface:    "#1e1e2e"
    readonly property color surfaceAlt: "#313244"
    readonly property color border:     "#45475a"
    readonly property color text:       "#cdd6f4"
    readonly property color subtext:    "#a6adc8"
    readonly property color blue:       "#89b4fa"
    readonly property color green:      "#a6e3a1"
    readonly property color peach:      "#fab387"
    readonly property color red:        "#f38ba8"

    // Appearance
    property color accent:              "#cba6f7"
    property real barOpacity:           0.92
    property real popupOpacity:         0.95
    property bool blurEnabled:          true
    property int barHeight:             38
    property int pillRadius:            14
    property int barMarginTop:          8
    property int barMarginSide:         12

    // Module toggles
    property bool showWorkspaces:       true
    property int tagCount:              9
    property bool showLayout:           true
    property bool showTitle:            true
    property bool showTray:             true
    property bool showWifi:             true
    property bool showBluetooth:        true
    property bool showBrightness:       true
    property bool showAudio:            true
    property bool showBattery:          true

    // Wallpaper
    property string wallpaperPath:      ""

    readonly property string fontFamily: "Rubik, Sans"

    function withAlpha(col, a) {
        return Qt.rgba(col.r, col.g, col.b, a);
    }

    function resetDefaults() {
        accent = "#cba6f7";
        barOpacity = 0.92;
        popupOpacity = 0.95;
        blurEnabled = true;
        barHeight = 38;
        pillRadius = 14;
        barMarginTop = 8;
        barMarginSide = 12;
        showWorkspaces = true;
        tagCount = 9;
        showLayout = true;
        showTitle = true;
        showTray = true;
        showWifi = true;
        showBluetooth = true;
        showBrightness = true;
        showAudio = true;
        showBattery = true;
    }
}
