import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire

PanelWindow {
    /* POPUP_ANIM_BLOCK */
    readonly property bool popupTargetOpen: ShellState.activePopup === "settings"
    property bool popupShown: popupTargetOpen
    onPopupTargetOpenChanged: {
        if (popupTargetOpen) {
            popupKeepOpenTimer.stop();
            popupShown = true;
        } else {
            popupKeepOpenTimer.restart();
        }
    }
    Timer {
        id: popupKeepOpenTimer
        interval: 170
        repeat: false
        onTriggered: popupShown = popupTargetOpen
    }


    id: win
    required property var targetScreen
    screen: targetScreen
    visible: popupShown

    anchors { top: true; left: true; right: true; bottom: true }
    color: Theme.withAlpha(Theme.base, 0.45)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    property int pageIndex: 0
    property string selectedSsid: ""
    property string selectedSecurity: ""
    property string selectedBtMac: ""
    property string selectedBtName: ""
    property bool selectedBtConnected: false

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volVal: sink?.audio ? Math.min(1.0, sink.audio.volume) : 0

    component CustomSlider: ColumnLayout {
        id: sl
        property string label: ""
        property string displayValue: ""
        property real value: 0.5
        property real minVal: 0.0
        property real maxVal: 1.0
        signal valueEdited(real newVal)
        Layout.fillWidth: true
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            Text { text: sl.label; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 13 }
            Item { Layout.fillWidth: true }
            Text { text: sl.displayValue; color: Theme.accent; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true }
        }

        Rectangle {
            id: track
            Layout.fillWidth: true
            height: 12; radius: 6
            color: Theme.base; border.color: Theme.border; border.width: 1

            readonly property real ratio: Math.max(0, Math.min(1, (sl.value - sl.minVal) / Math.max(0.0001, sl.maxVal - sl.minVal)))

            Rectangle {
                width: parent.width * parent.ratio
                height: parent.height; radius: 6; color: Theme.accent
            }

            Rectangle {
                x: Math.max(0, Math.min(parent.width - width, parent.width * parent.ratio - width / 2))
                anchors.verticalCenter: parent.verticalCenter
                width: 18; height: 18; radius: 9
                color: Theme.text; border.color: Theme.accent; border.width: 2
            }

            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                function updateAt(mx) {
                    const r = Math.max(0, Math.min(1, mx / track.width));
                    sl.valueEdited(sl.minVal + r * (sl.maxVal - sl.minVal));
                }
                onPressed: mouse => updateAt(mouse.x)
                onPositionChanged: mouse => { if (pressed) updateAt(mouse.x); }
            }
        }
    }

    component CustomToggle: RowLayout {
        id: tg
        property string label: ""
        property string subtitle: ""
        property bool checked: false
        signal toggled(bool nextVal)
        Layout.fillWidth: true
        spacing: 12

        ColumnLayout {
            Layout.fillWidth: true; spacing: 2
            Text { text: tg.label; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true }
            Text { visible: tg.subtitle.length > 0; text: tg.subtitle; color: Theme.subtext; font.family: Theme.fontFamily; font.pixelSize: 11 }
        }

        Rectangle {
            width: 46; height: 24; radius: 12
            color: tg.checked ? Theme.accent : Theme.base
            border.color: tg.checked ? Theme.accent : Theme.border; border.width: 1
            Behavior on color { ColorAnimation { duration: 140 } }

            Rectangle {
                x: tg.checked ? parent.width - width - 3 : 3
                anchors.verticalCenter: parent.verticalCenter
                width: 18; height: 18; radius: 9
                color: tg.checked ? Theme.base : Theme.subtext
                Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            }

            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: tg.toggled(!tg.checked)
            }
        }
    }

    MouseArea { anchors.fill: parent; onClicked: ShellState.close() }

    Rectangle {

        /* POPUP_CARD_ANIM */
        opacity: popupTargetOpen ? 1.0 : 0.0
        scale: popupTargetOpen ? 1.0 : 0.96
        transform: Translate { y: popupTargetOpen ? 0 : -6 }
        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        anchors.centerIn: parent
        width: 820; height: 540; radius: 20
        color: Theme.withAlpha(Theme.surface, Theme.popupOpacity)
        border.color: Theme.border; border.width: 1

        MouseArea { anchors.fill: parent }

        RowLayout {
            anchors.fill: parent; spacing: 0

            // LEFT SIDEBAR
            Rectangle {
                Layout.fillHeight: true; Layout.preferredWidth: 205
                color: Theme.withAlpha(Theme.base, 0.75); radius: 20

                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 16; spacing: 8

                    Text {
                        text: "Shell Settings"
                        font.family: Theme.fontFamily; font.pixelSize: 17; font.bold: true; color: Theme.accent
                        Layout.bottomMargin: 8
                    }

                    Repeater {
                        model: [
                            { name: "Appearance",     badge: "UI" },
                            { name: "Wallpaper",      badge: "BG" },
                            { name: "Bar & Modules",  badge: "BAR" },
                            { name: "Wi-Fi",          badge: "NET" },
                            { name: "Bluetooth",      badge: "BT" },
                            { name: "System & Power", badge: "SYS" }
                        ]
                        delegate: Rectangle {
                            required property int index
                            required property var modelData
                            Layout.fillWidth: true; height: 38; radius: 11
                            color: win.pageIndex === index ? Theme.accent : "transparent"

                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 10
                                Text {
                                    text: modelData.badge; font.family: Theme.fontFamily; font.pixelSize: 10; font.bold: true
                                    color: win.pageIndex === index ? Theme.base : Theme.subtext
                                }
                                Text {
                                    Layout.fillWidth: true; text: modelData.name; font.family: Theme.fontFamily; font.pixelSize: 13
                                    font.bold: win.pageIndex === index
                                    color: win.pageIndex === index ? Theme.base : Theme.text
                                }
                            }

                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    win.pageIndex = index;
                                    if (index === 1) ShellState.scanWallpapers();
                                    else if (index === 3) { ShellState.refreshSystemStatus(); ShellState.scanWifi(); }
                                    else if (index === 4) { ShellState.refreshSystemStatus(); ShellState.scanBluetooth(); }
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    Rectangle {
                        Layout.fillWidth: true; height: 34; radius: 10; color: Theme.surfaceAlt
                        Text { anchors.centerIn: parent; text: "Close"; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true; color: Theme.text }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.close() }
                    }
                }
            }

            // RIGHT CONTENT AREA
            Item {
                Layout.fillWidth: true; Layout.fillHeight: true

                // PAGE 0: APPEARANCE
                Flickable {
                    visible: win.pageIndex === 0
                    anchors.fill: parent; anchors.margins: 22; contentHeight: appCol.implicitHeight; clip: true

                    ColumnLayout {
                        id: appCol; width: parent.width; spacing: 15
                        Text { text: "Appearance & Display"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 18; font.bold: true }

                        ColumnLayout {
                            spacing: 8
                            Text { text: "Accent Color"; color: Theme.subtext; font.family: Theme.fontFamily; font.pixelSize: 12 }
                            RowLayout {
                                spacing: 10
                                Repeater {
                                    model: ["#cba6f7", "#89b4fa", "#a6e3a1", "#fab387", "#f38ba8", "#94e2d5", "#f9e2af"]
                                    delegate: Rectangle {
                                        required property string modelData
                                        width: 28; height: 28; radius: 14; color: modelData
                                        border.width: Theme.accent.toString() === modelData ? 2 : 0
                                        border.color: Theme.text
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Theme.accent = modelData; ShellState.saveSettings(); } }
                                    }
                                }
                            }
                        }

                        CustomSlider {
                            label: "Bar Opacity"; displayValue: Math.round(Theme.barOpacity * 100) + "%"
                            value: Theme.barOpacity; minVal: 0.25; maxVal: 1.0
                            onValueEdited: v => { Theme.barOpacity = Math.round(v * 100) / 100; ShellState.saveSettings(); }
                        }

                        CustomSlider {
                            label: "Popup Opacity"; displayValue: Math.round(Theme.popupOpacity * 100) + "%"
                            value: Theme.popupOpacity; minVal: 0.40; maxVal: 1.0
                            onValueEdited: v => { Theme.popupOpacity = Math.round(v * 100) / 100; ShellState.saveSettings(); }
                        }

                        CustomSlider {
                            label: "Screen Brightness"; displayValue: ShellState.brightnessPct + "%"
                            value: ShellState.brightnessPct; minVal: 1; maxVal: 100
                            onValueEdited: v => ShellState.setBrightness(v)
                        }

                        CustomSlider {
                            label: "Corner Radius"; displayValue: Theme.pillRadius + " px"
                            value: Theme.pillRadius; minVal: 0; maxVal: 22
                            onValueEdited: v => { Theme.pillRadius = Math.round(v); ShellState.saveSettings(); }
                        }

                        CustomSlider {
                            label: "Bar Height"; displayValue: Theme.barHeight + " px"
                            value: Theme.barHeight; minVal: 28; maxVal: 48
                            onValueEdited: v => { Theme.barHeight = Math.round(v); ShellState.saveSettings(); }
                        }

                        CustomToggle {
                            label: "Compositor Layer Blur"; subtitle: "Writes MangoWC blur layerrule and reloads config"
                            checked: Theme.blurEnabled; onToggled: val => ShellState.applyBlur(val)
                        }

                        CustomToggle {
                            label: "Floating Bar Margins"; subtitle: "Detach bar pills from screen edges"
                            checked: Theme.barMarginTop > 0
                            onToggled: val => { Theme.barMarginTop = val ? 8 : 0; Theme.barMarginSide = val ? 12 : 0; ShellState.saveSettings(); }
                        }
                    }
                }

                // PAGE 1: WALLPAPER
                ColumnLayout {
                    visible: win.pageIndex === 1
                    anchors.fill: parent; anchors.margins: 22; spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "Wallpaper Picker"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 18; font.bold: true }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            width: 84; height: 28; radius: 8; color: Theme.surfaceAlt
                            Text { anchors.centerIn: parent; text: "Rescan"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.scanWallpapers() }
                        }
                    }

                    Text {
                        Layout.fillWidth: true; elide: Text.ElideMiddle
                        text: Theme.wallpaperPath.length > 0 ? ("Active: " + Theme.wallpaperPath) : "Click a wallpaper or enter path below"
                        color: Theme.subtext; font.family: Theme.fontFamily; font.pixelSize: 11
                    }

                    RowLayout {
                        Layout.fillWidth: true; spacing: 8
                        Rectangle {
                            Layout.fillWidth: true; height: 32; radius: 8
                            color: Theme.base; border.color: Theme.border; border.width: 1
                            TextInput {
                                id: wpInput; anchors.fill: parent; anchors.margins: 8
                                color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; clip: true
                                text: Theme.wallpaperPath
                                onAccepted: ShellState.applyWallpaper(text.trim())
                            }
                        }
                        Rectangle {
                            width: 72; height: 32; radius: 8; color: Theme.accent
                            Text { anchors.centerIn: parent; text: "Apply"; color: Theme.base; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.applyWallpaper(wpInput.text.trim()) }
                        }
                    }

                    GridView {
                        Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                        cellWidth: 185; cellHeight: 112; model: ShellState.wallpapers
                        delegate: Item {
                            required property string modelData
                            width: 177; height: 104
                            Rectangle {
                                anchors.fill: parent; radius: 10; color: Theme.base; clip: true
                                border.width: Theme.wallpaperPath === modelData ? 2 : 1
                                border.color: Theme.wallpaperPath === modelData ? Theme.accent : Theme.border
                                Image {
                                    anchors.fill: parent; anchors.margins: 2
                                    source: "file://" + modelData; fillMode: Image.PreserveAspectCrop
                                    asynchronous: true; sourceSize.width: 240
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: { wpInput.text = modelData; ShellState.applyWallpaper(modelData); }
                                }
                            }
                        }
                    }
                }

                // PAGE 2: BAR & MODULES
                Flickable {
                    visible: win.pageIndex === 2
                    anchors.fill: parent; anchors.margins: 22; contentHeight: barCol.implicitHeight; clip: true

                    ColumnLayout {
                        id: barCol; width: parent.width; spacing: 12
                        Text { text: "Bar Modules"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 18; font.bold: true }

                        CustomToggle { label: "Workspaces"; subtitle: "MangoWC tag pills"; checked: Theme.showWorkspaces; onToggled: v => { Theme.showWorkspaces = v; ShellState.saveSettings(); } }
                        CustomSlider { label: "Workspace Tag Count"; displayValue: Theme.tagCount + " tags"; value: Theme.tagCount; minVal: 4; maxVal: 9; onValueEdited: v => { Theme.tagCount = Math.round(v); ShellState.saveSettings(); } }
                        CustomToggle { label: "Layout Indicator"; subtitle: "Current tiling layout badge"; checked: Theme.showLayout; onToggled: v => { Theme.showLayout = v; ShellState.saveSettings(); } }
                        CustomToggle { label: "Active Window Title"; subtitle: "Focused window title"; checked: Theme.showTitle; onToggled: v => { Theme.showTitle = v; ShellState.saveSettings(); } }
                        CustomToggle { label: "System Tray"; subtitle: "Tray icons"; checked: Theme.showTray; onToggled: v => { Theme.showTray = v; ShellState.saveSettings(); } }
                        CustomToggle { label: "Wi-Fi Icon"; subtitle: "Show Wi-Fi icon on bar"; checked: Theme.showWifi; onToggled: v => { Theme.showWifi = v; ShellState.saveSettings(); } }
                        CustomToggle { label: "Bluetooth Icon"; subtitle: "Show Bluetooth icon on bar"; checked: Theme.showBluetooth; onToggled: v => { Theme.showBluetooth = v; ShellState.saveSettings(); } }
                        CustomToggle { label: "Brightness Module"; subtitle: "Show brightness icon & percentage"; checked: Theme.showBrightness; onToggled: v => { Theme.showBrightness = v; ShellState.saveSettings(); } }
                        CustomToggle { label: "Audio Module"; subtitle: "Show volume icon & percentage"; checked: Theme.showAudio; onToggled: v => { Theme.showAudio = v; ShellState.saveSettings(); } }
                        CustomToggle { label: "Battery Module"; subtitle: "Show battery icon & percentage"; checked: Theme.showBattery; onToggled: v => { Theme.showBattery = v; ShellState.saveSettings(); } }
                        CustomToggle { label: "Enable Dock"; subtitle: "Show floating dock for pinned apps"; checked: ShellState.dockEnabled; onToggled: v => { ShellState.dockEnabled = v; ShellState.saveSettings(); } }
                        RowLayout { visible: ShellState.dockEnabled; Layout.fillWidth: true; spacing: 8; Repeater { model: [{ key: "always", label: "Always" }, { key: "autohide", label: "Auto-hide" }, { key: "smarthide", label: "Smart hide" }]; delegate: Rectangle { required property var modelData; readonly property bool selected: ShellState.dockMode === modelData.key; Layout.fillWidth: true; height: 32; radius: 9; color: selected ? Theme.accent : Theme.base; border.color: selected ? Theme.accent : Theme.border; border.width: 1; Text { anchors.centerIn: parent; text: modelData.label; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: selected; color: selected ? Theme.base : Theme.text } MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setDockMode(modelData.key) } } } }
                    }
                }

                // PAGE 3: WI-FI TAB (Available networks + password connect)
                ColumnLayout {
                    visible: win.pageIndex === 3
                    anchors.fill: parent; anchors.margins: 22; spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "Wi-Fi Networks"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 18; font.bold: true }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            width: 96; height: 28; radius: 8; color: Theme.surfaceAlt
                            Text { anchors.centerIn: parent; text: ShellState.wifiScanning ? "Scanning..." : "Scan"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.scanWifi() }
                        }
                    }

                    CustomToggle {
                        label: "Wi-Fi Radio"
                        subtitle: ShellState.wifiEnabled ? (ShellState.wifiSsid.length > 0 ? ("Connected: " + ShellState.wifiSsid) : "Enabled") : "Disabled"
                        checked: ShellState.wifiEnabled
                        onToggled: v => ShellState.toggleWifi()
                    }

                    // Scrollable list of Wi-Fi networks
                    ListView {
                        Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 6
                        model: ShellState.wifiNetworks
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isSelected: win.selectedSsid === modelData.ssid
                            width: ListView.view ? ListView.view.width : 540
                            height: 42; radius: 10
                            color: isSelected ? Theme.surfaceAlt : Theme.withAlpha(Theme.base, 0.75)
                            border.width: 1
                            border.color: modelData.inUse ? Theme.green : (isSelected ? Theme.accent : Theme.border)

                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 10
                                Text {
                                    Layout.fillWidth: true; elide: Text.ElideRight
                                    text: modelData.ssid
                                    color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: modelData.inUse || isSelected
                                }
                                Text {
                                    text: modelData.security
                                    color: Theme.subtext; font.family: Theme.fontFamily; font.pixelSize: 11
                                }
                                Text {
                                    text: modelData.signal + "%"
                                    color: Theme.blue; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true
                                }
                                Text {
                                    visible: modelData.inUse
                                    text: "Connected"
                                    color: Theme.green; font.family: Theme.fontFamily; font.pixelSize: 11; font.bold: true
                                }
                            }

                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    win.selectedSsid = modelData.ssid;
                                    win.selectedSecurity = modelData.security;
                                    wifiPwInput.text = "";
                                }
                            }
                        }
                    }

                    // Selected network + password box + connect button
                    Rectangle {
                        Layout.fillWidth: true; radius: 12; color: Theme.withAlpha(Theme.base, 0.85)
                        border.color: Theme.border; border.width: 1
                        height: wifiConnectCol.implicitHeight + 20

                        ColumnLayout {
                            id: wifiConnectCol; anchors.fill: parent; anchors.margins: 10; spacing: 8
                            Text {
                                text: win.selectedSsid.length > 0
                                    ? ("Selected: " + win.selectedSsid + " (" + win.selectedSecurity + ")")
                                    : "Select a Wi-Fi network above"
                                color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true
                            }
                            RowLayout {
                                Layout.fillWidth: true; spacing: 8
                                Rectangle {
                                    Layout.fillWidth: true; height: 34; radius: 8
                                    color: Theme.surface; border.color: Theme.border; border.width: 1
                                    TextInput {
                                        id: wifiPwInput; anchors.fill: parent; anchors.margins: 8
                                        echoMode: TextInput.Password
                                        color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; clip: true
                                        onAccepted: ShellState.connectWifi(win.selectedSsid, text)
                                    }
                                    Text {
                                        anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter
                                        visible: wifiPwInput.text.length === 0
                                        text: "Wi-Fi password (leave empty if open or saved)"
                                        color: Theme.subtext; font.family: Theme.fontFamily; font.pixelSize: 11
                                    }
                                }
                                Rectangle {
                                    width: 96; height: 34; radius: 8
                                    color: win.selectedSsid.length > 0 ? Theme.accent : Theme.surfaceAlt
                                    Text {
                                        anchors.centerIn: parent; text: "Connect"
                                        color: win.selectedSsid.length > 0 ? Theme.base : Theme.subtext
                                        font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.connectWifi(win.selectedSsid, wifiPwInput.text)
                                    }
                                }
                            }
                            Text {
                                visible: ShellState.wifiStatusMsg.length > 0
                                text: ShellState.wifiStatusMsg
                                color: Theme.peach; font.family: Theme.fontFamily; font.pixelSize: 11; elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                    }
                }

                // PAGE 4: BLUETOOTH TAB (Device list + connect/disconnect, no password)
                ColumnLayout {
                    visible: win.pageIndex === 4
                    anchors.fill: parent; anchors.margins: 22; spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "Bluetooth Devices"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 18; font.bold: true }
                        Item { Layout.fillWidth: true }
                        Rectangle {
                            width: 96; height: 28; radius: 8; color: Theme.surfaceAlt
                            Text { anchors.centerIn: parent; text: ShellState.btScanning ? "Scanning..." : "Scan"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.scanBluetooth() }
                        }
                    }

                    CustomToggle {
                        label: "Bluetooth Adapter"
                        subtitle: ShellState.btEnabled ? "Powered on" : "Powered off"
                        checked: ShellState.btEnabled
                        onToggled: v => ShellState.toggleBluetooth()
                    }

                    ListView {
                        Layout.fillWidth: true; Layout.fillHeight: true; clip: true; spacing: 6
                        model: ShellState.btDevices
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isSelected: win.selectedBtMac === modelData.mac
                            width: ListView.view ? ListView.view.width : 540
                            height: 42; radius: 10
                            color: isSelected ? Theme.surfaceAlt : Theme.withAlpha(Theme.base, 0.75)
                            border.width: 1
                            border.color: modelData.connected ? Theme.green : (isSelected ? Theme.accent : Theme.border)

                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 10
                                Text {
                                    Layout.fillWidth: true; elide: Text.ElideRight
                                    text: modelData.name
                                    color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: modelData.connected || isSelected
                                }
                                Text {
                                    text: modelData.mac
                                    color: Theme.subtext; font.family: Theme.fontFamily; font.pixelSize: 11
                                }
                                Text {
                                    text: modelData.connected ? "Connected" : "Paired / Found"
                                    color: modelData.connected ? Theme.green : Theme.accent
                                    font.family: Theme.fontFamily; font.pixelSize: 11; font.bold: true
                                }
                            }

                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    win.selectedBtMac = modelData.mac;
                                    win.selectedBtName = modelData.name;
                                    win.selectedBtConnected = modelData.connected;
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; radius: 12; color: Theme.withAlpha(Theme.base, 0.85)
                        border.color: Theme.border; border.width: 1
                        height: btConnectCol.implicitHeight + 20

                        ColumnLayout {
                            id: btConnectCol; anchors.fill: parent; anchors.margins: 10; spacing: 8
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    Layout.fillWidth: true; elide: Text.ElideRight
                                    text: win.selectedBtMac.length > 0
                                        ? ("Selected: " + win.selectedBtName + " (" + win.selectedBtMac + ")")
                                        : "Select a Bluetooth device above"
                                    color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true
                                }
                                Rectangle {
                                    width: 112; height: 34; radius: 8
                                    color: win.selectedBtMac.length > 0 ? (win.selectedBtConnected ? Theme.red : Theme.accent) : Theme.surfaceAlt
                                    Text {
                                        anchors.centerIn: parent
                                        text: win.selectedBtConnected ? "Disconnect" : "Connect"
                                        color: win.selectedBtMac.length > 0 ? Theme.base : Theme.subtext
                                        font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.connectBluetooth(win.selectedBtMac, win.selectedBtConnected)
                                    }
                                }
                            }
                            Text {
                                visible: ShellState.btStatusMsg.length > 0
                                text: ShellState.btStatusMsg
                                color: Theme.peach; font.family: Theme.fontFamily; font.pixelSize: 11; elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                    }
                }

                // PAGE 5: SYSTEM & POWER
                ColumnLayout {
                    visible: win.pageIndex === 5
                    anchors.fill: parent; anchors.margins: 22; spacing: 16

                    Text { text: "System & Session"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 18; font.bold: true }

                    CustomSlider {
                        label: "Output Volume"
                        displayValue: win.sink?.audio?.muted ? "Muted" : Math.round(win.volVal * 100) + "%"
                        value: win.volVal; minVal: 0; maxVal: 1
                        onValueEdited: v => { if (!win.sink || !win.sink.ready || !win.sink.audio || win.sink.audio.bound === false) return; win.sink.audio.muted = false; win.sink.audio.volume = v; }
                    }

                    CustomToggle {
                        label: "Mute Output Audio"; subtitle: "Toggle default PipeWire sink mute"
                        checked: win.sink?.audio?.muted ?? false
                        onToggled: v => { if (!win.sink || !win.sink.ready || !win.sink.audio || win.sink.audio.bound === false) return; win.sink.audio.muted = v; }
                    }

                    RowLayout {
                        Layout.fillWidth: true; spacing: 10
                        Repeater {
                            model: [
                                { label: "Lock",     cmd: ["loginctl", "lock-session"], danger: false },
                                { label: "Sleep",    cmd: ["systemctl", "suspend"],     danger: false },
                                { label: "Reboot",   cmd: ["systemctl", "reboot"],      danger: true  },
                                { label: "Poweroff", cmd: ["systemctl", "poweroff"],    danger: true  }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true; height: 42; radius: 12
                                color: modelData.danger ? Theme.red : Theme.surfaceAlt
                                Text {
                                    anchors.centerIn: parent; text: modelData.label
                                    font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true
                                    color: modelData.danger ? Theme.base : Theme.text
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: { ShellState.close(); Quickshell.execDetached(modelData.cmd); }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true; height: 40; radius: 12; color: Theme.surfaceAlt
                        Text { anchors.centerIn: parent; text: "Reload MangoWC Config"; color: Theme.blue; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["mmsg", "-s", "-d", "reload_config"]) }
                    }

                    Rectangle {
                        Layout.fillWidth: true; height: 40; radius: 12; color: Theme.surfaceAlt
                        Text { anchors.centerIn: parent; text: "Reset Shell Settings to Defaults"; color: Theme.peach; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Theme.resetDefaults(); ShellState.saveSettings(); } }
                    }

                    Item { Layout.fillHeight: true }
                }
            }
        }
    }
}
