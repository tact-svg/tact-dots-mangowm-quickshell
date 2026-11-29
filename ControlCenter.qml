import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

PanelWindow {
    id: win
    required property var targetScreen
    screen: targetScreen

    readonly property bool popupTargetOpen: ShellState.activePopup === "control"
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

    visible: popupShown
    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volVal: sink?.audio ? Math.min(1.0, sink.audio.volume) : 0
    readonly property bool isMuted: sink?.audio ? Boolean(sink.audio.muted) : false

    readonly property var batDev: UPower.displayDevice
    readonly property bool hasBat: !!(batDev && batDev.ready && batDev.isLaptopBattery)
    readonly property int batPct: hasBat ? Math.round((batDev.percentage ?? 0) * 100) : 0
    readonly property bool isCharging: hasBat ? Boolean(batDev.state === UPowerDeviceState.Charging) : false

    readonly property var activeToplevels: {
        const raw = ToplevelManager?.toplevels?.values ?? [];
        return Array.from(raw).filter(t => t);
    }

    function setVol(v) {
        const clamped = Math.max(0.0, Math.min(1.0, v));
        if (sink && sink.audio) {
            sink.audio.volume = clamped;
            if (clamped > 0 && sink.audio.muted) sink.audio.muted = false;
        }
    }

    function focusToplevel(top) {
        if (!top) return;
        if (typeof top.activate === "function") top.activate();
        ShellState.close();
    }

    MouseArea {
        anchors.fill: parent
        onClicked: ShellState.close()
    }

    Rectangle {
        id: ccCard
        anchors.top: parent.top
        anchors.topMargin: Theme.barHeight + Theme.barMarginTop + 8
        anchors.right: parent.right
        anchors.rightMargin: 12
        width: 356
        height: Math.min(620, ccCol.implicitHeight + 28)
        radius: 18
        color: Theme.withAlpha(Theme.surface, Theme.popupOpacity > 0.1 ? Theme.popupOpacity : 0.95)
        border.color: Theme.border
        border.width: 1

        opacity: popupTargetOpen ? 1.0 : 0.0
        scale: popupTargetOpen ? 1.0 : 0.96
        transform: Translate { y: popupTargetOpen ? 0 : -6 }
        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: ccCol
            anchors.fill: parent
            anchors.margins: 14
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "Control Center"
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    font.bold: true
                    color: Theme.text
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    width: 68; height: 24; radius: 12
                    color: Theme.surfaceAlt
                    border.color: Theme.border; border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: "Settings"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.bold: true
                        color: Theme.text
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.toggle("settings")
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    Layout.fillWidth: true
                    height: 54
                    radius: 14
                    color: ShellState.wifiEnabled ? Theme.blue : Theme.surfaceAlt
                    border.color: Theme.border; border.width: 1
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 8
                        Text {
                            text: ShellState.wifiEnabled ? "" : "󰖪"
                            font.family: Theme.fontFamily; font.pixelSize: 14
                            color: ShellState.wifiEnabled ? Theme.base : Theme.text
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 1
                            Text {
                                text: "Wi-Fi"; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true
                                color: ShellState.wifiEnabled ? Theme.base : Theme.text
                            }
                            Text {
                                text: ShellState.wifiEnabled ? (ShellState.wifiSsid || "On") : "Off"
                                font.family: Theme.fontFamily; font.pixelSize: 10; elide: Text.ElideRight
                                color: ShellState.wifiEnabled ? Theme.base : Theme.subtext
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.toggleWifi()
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 54
                    radius: 14
                    color: ShellState.btEnabled ? Theme.accent : Theme.surfaceAlt
                    border.color: Theme.border; border.width: 1
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 8
                        Text {
                            text: ShellState.btEnabled ? "󰂯" : "󰂲"
                            font.family: "FiraCode Nerd Font"; font.pixelSize: 14
                            color: ShellState.btEnabled ? Theme.base : Theme.text
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 1
                            Text {
                                text: "Bluetooth"; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true
                                color: ShellState.btEnabled ? Theme.base : Theme.text
                            }
                            Text {
                                text: ShellState.btEnabled ? "On" : "Off"
                                font.family: Theme.fontFamily; font.pixelSize: 10
                                color: ShellState.btEnabled ? Theme.base : Theme.subtext
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.toggleBluetooth()
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 44
                radius: 14
                color: Theme.surfaceAlt
                border.color: Theme.border; border.width: 1
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 8
                    Text {
                        text: win.hasBat ? (win.isCharging ? "󰂄" : "") : "󰂑"
                        font.family: Theme.fontFamily; font.pixelSize: 14
                        color: !win.hasBat ? Theme.subtext : (win.isCharging ? Theme.green : (win.batPct <= 20 ? Theme.red : Theme.text))
                    }
                    Text {
                        text: win.hasBat ? ("Battery" + (win.isCharging ? " (Charging)" : "")) : "Battery"
                        font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true; color: Theme.text
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: win.hasBat ? (win.batPct + "%") : "AC / Desktop"
                        font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true
                        color: !win.hasBat ? Theme.subtext : (win.isCharging ? Theme.green : (win.batPct <= 20 ? Theme.red : Theme.text))
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 60
                radius: 14
                color: Theme.surfaceAlt
                border.color: Theme.border; border.width: 1
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 10; spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: (win.isMuted || win.volVal <= 0.001) ? "󰖁  Muted" : "  Sound"
                            font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true; color: Theme.text
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: Math.round(win.volVal * 100) + "%"
                            font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.subtext
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true; height: 14; radius: 7
                        color: Theme.base; border.color: Theme.border; border.width: 1; clip: true
                        Rectangle {
                            width: parent.width * win.volVal; height: parent.height; radius: 7
                            color: Theme.green
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => win.setVol(mouse.x / Math.max(1, width))
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                height: 60
                radius: 14
                color: Theme.surfaceAlt
                border.color: Theme.border; border.width: 1
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 10; spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "󰃠  Display"; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true; color: Theme.text
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: ShellState.brightnessPct + "%"
                            font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.subtext
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true; height: 14; radius: 7
                        color: Theme.base; border.color: Theme.border; border.width: 1; clip: true
                        Rectangle {
                            width: parent.width * Math.max(0, Math.min(1, ShellState.brightnessPct / 100))
                            height: parent.height; radius: 7; color: Theme.peach
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => ShellState.setBrightness(Math.round((mouse.x / Math.max(1, width)) * 100))
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: appsCol.implicitHeight + 20
                radius: 14
                color: Theme.surfaceAlt
                border.color: Theme.border; border.width: 1
                ColumnLayout {
                    id: appsCol
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.margins: 10
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: "Active Apps"
                            font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true; color: Theme.text
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: win.activeToplevels.length
                            font.family: Theme.fontFamily; font.pixelSize: 11; font.bold: true; color: Theme.accent
                        }
                    }
                    Text {
                        visible: win.activeToplevels.length === 0
                        text: "No active windows"
                        font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.subtext
                    }
                    Repeater {
                        model: win.activeToplevels
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            height: 28
                            radius: 8
                            color: appRowMouse.containsMouse ? Theme.base : "transparent"
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 8
                                Text {
                                    text: "•"
                                    font.family: Theme.fontFamily; font.pixelSize: 12; color: Theme.accent
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.title || modelData.appId || "Window"
                                    font.family: Theme.fontFamily; font.pixelSize: 11; color: Theme.text
                                    elide: Text.ElideRight
                                }
                                Text {
                                    visible: Boolean(modelData.appId)
                                    text: modelData.appId || ""
                                    font.family: Theme.fontFamily; font.pixelSize: 10; color: Theme.subtext
                                }
                            }
                            MouseArea {
                                id: appRowMouse
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: win.focusToplevel(modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
