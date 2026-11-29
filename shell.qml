import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Mpris

ShellRoot {
    Variants {
        model: Quickshell.screens

        delegate: Item {
            required property var modelData
            readonly property var players: Mpris.players?.values ?? []
            readonly property var activePlayer: players.length > 0 ? (players.find(p => p.isPlaying) ?? players[0]) : null
            readonly property var sink: Pipewire.defaultAudioSink
            readonly property int volPct: sink?.audio ? Math.round(Math.min(1.0, sink.audio.volume) * 100) : 0
            readonly property var batDev: UPower.displayDevice
            readonly property bool hasBat: !!(batDev && batDev.ready && batDev.isLaptopBattery)
            readonly property int batPct: hasBat ? Math.round((batDev.percentage ?? 0) * 100) : 0

            PwObjectTracker {
                objects: sink ? [sink] : []
            }

            PanelWindow {
                id: barWin
                screen: modelData
                anchors { top: true; left: true; right: true }
                margins { top: Theme.barMarginTop; left: Theme.barMarginSide; right: Theme.barMarginSide }
                implicitHeight: Theme.barHeight + 8
                color: "transparent"
                exclusionMode: ExclusionMode.Auto
                WlrLayershell.layer: WlrLayer.Top

                Rectangle {
                    id: searchPill
                    anchors.left: parent.left
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: 28
                    height: Theme.barHeight
                    radius: Theme.pillRadius
                    color: ShellState.activePopup === "launcher" ? Theme.surfaceAlt : Theme.withAlpha(Theme.surface, Theme.barOpacity)
                    border.color: ShellState.activePopup === "launcher" ? Theme.accent : Theme.border
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "🔍"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.toggle("launcher")
                    }
                }

                Rectangle {
                    id: leftPill
                    visible: Theme.showWorkspaces || Theme.showLayout || (Theme.showTitle && MangoIpc.activeTitle.length > 0)
                    anchors.left: parent.left
                    anchors.leftMargin: 44
                    anchors.verticalCenter: parent.verticalCenter
                    height: Theme.barHeight
                    radius: Theme.pillRadius
                    color: Theme.withAlpha(Theme.surface, Theme.barOpacity)
                    border.color: Theme.border
                    border.width: 1
                    implicitWidth: leftRow.implicitWidth + 20

                    RowLayout {
                        id: leftRow
                        anchors.centerIn: parent
                        spacing: 6

                        Repeater {
                            model: Theme.showWorkspaces ? Theme.tagCount : 0
                            delegate: Rectangle {
                                required property int index
                                readonly property int tagNum: index + 1
                                readonly property int bit: 1 << index
                                readonly property bool isActive: (MangoIpc.activeTagMask & bit) !== 0
                                readonly property bool isOccupied: (MangoIpc.occupiedTagMask & bit) !== 0
                                readonly property bool isUrgent: (MangoIpc.urgentTagMask & bit) !== 0
                                width: isActive ? 26 : 22
                                height: 22
                                radius: 11
                                color: isActive ? Theme.accent : (isOccupied ? Theme.surfaceAlt : "transparent")
                                border.color: isUrgent ? Theme.red : (isActive ? Theme.accent : Theme.border)
                                border.width: 1

                                Text {
                                    anchors.centerIn: parent
                                    text: tagNum
                                    color: isActive ? Theme.base : Theme.text
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: isActive
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: MangoIpc.focusTag(tagNum)
                                }
                            }
                        }

                        Rectangle {
                            visible: Theme.showLayout && (MangoIpc.activeLayout || "").length > 0
                            height: 22
                            radius: 11
                            color: Theme.surfaceAlt
                            implicitWidth: layoutTxt.implicitWidth + 14
                            Text {
                                id: layoutTxt
                                anchors.centerIn: parent
                                text: MangoIpc.activeLayout || ""
                                color: Theme.blue
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.bold: true
                            }
                        }

                        Text {
                            visible: Theme.showTitle && (MangoIpc.activeTitle || "").length > 0
                            text: MangoIpc.activeTitle || ""
                            color: Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            elide: Text.ElideRight
                            Layout.maximumWidth: 240
                        }
                    }
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    height: Theme.barHeight
                    radius: Theme.pillRadius
                    color: Theme.withAlpha(Theme.surface, Theme.barOpacity)
                    border.color: Theme.border
                    border.width: 1
                    implicitWidth: centerRow.implicitWidth + 22

                    RowLayout {
                        id: centerRow
                        anchors.centerIn: parent
                        spacing: 10

                        Text {
                            id: clockTxt
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                            Timer {
                                interval: 1000
                                running: true
                                repeat: true
                                triggeredOnStart: true
                                onTriggered: clockTxt.text = Qt.formatDateTime(new Date(), "ddd d MMM  HH:mm")
                            }
                                                    MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.toggle("dashboard")
                            }
                        }

                        Rectangle {
                            visible: activePlayer !== null
                            height: 22
                            radius: 11
                            color: ShellState.activePopup === "media" ? Theme.accent : Theme.surfaceAlt
                            implicitWidth: mediaTxt.implicitWidth + 14
                            Text {
                                id: mediaTxt
                                anchors.centerIn: parent
                                text: activePlayer ? ((activePlayer.isPlaying ? "▶ " : "⏸ ") + (activePlayer.trackTitle || "Media")) : ""
                                color: ShellState.activePopup === "media" ? Theme.base : Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.toggle("media")
                            }
                        }
                    }
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: Theme.barHeight
                    radius: Theme.pillRadius
                    color: Theme.withAlpha(Theme.surface, Theme.barOpacity)
                    border.color: Theme.border
                    border.width: 1
                    implicitWidth: rightRow.implicitWidth + 20

                    RowLayout {
                        id: rightRow
                        anchors.centerIn: parent
                        spacing: 10

                        Text {
                            visible: Theme.showWifi
                            text: ShellState.wifiEnabled ? (ShellState.wifiSsid ? " " + ShellState.wifiSsid : "") : "󰖪"
                            color: ShellState.wifiEnabled ? Theme.blue : Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { ShellState.refreshSystemStatus(); ShellState.toggle("control"); }
                        }

                        Text {
                            visible: Theme.showBluetooth
                            text: ShellState.btEnabled ? "󰂯" : "󰂲"
                            color: ShellState.btEnabled ? Theme.accent : Theme.subtext
                            font.family: "FiraCode Nerd Font"
                            font.pixelSize: 13
                        }

                        RowLayout {
                        visible: Theme.showBrightness
                        spacing: 6
                        Text { text: "󰃠"; color: Theme.peach; font.family: Theme.fontFamily; font.pixelSize: 12 }
                        Text { text: ShellState.brightnessPct + "%"; color: Theme.peach; font.family: Theme.fontFamily; font.pixelSize: 11 }
                    }

                    RowLayout {
                        visible: Theme.showAudio
                        spacing: 6
                        Text { text: ""; color: Theme.green; font.family: Theme.fontFamily; font.pixelSize: 12 }
                        Text { text: volPct + "%"; color: Theme.green; font.family: Theme.fontFamily; font.pixelSize: 11 }
                    }

                    RowLayout {
                        visible: Theme.showBattery && hasBat
                        spacing: 6
                        Text { text: ""; color: batPct <= 20 ? Theme.red : Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12 }
                        Text { text: batPct + "%"; color: batPct <= 20 ? Theme.red : Theme.text; font.family: Theme.fontFamily; font.pixelSize: 11 }
                    }

                        Repeater {
                            model: Theme.showTray ? SystemTray.items : 0
                            delegate: Item {
                                required property var modelData
                                Layout.preferredWidth: 20
                                Layout.preferredHeight: 20

                                Image {
                                    anchors.centerIn: parent
                                    source: modelData.icon
                                    width: 16
                                    height: 16
                                    sourceSize: Qt.size(16, 16)
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    onClicked: mouse => {
                                        if (mouse.button === Qt.LeftButton) modelData.activate()
                                        else if (modelData.hasMenu) modelData.display(barWin, mapToItem(barWin, 0, height).x, barWin.height + 6)
                                    }
                                }
                            }
                        }

                        Rectangle {
                            width: 24
                            height: 24
                            radius: 12
                            color: ShellState.activePopup === "settings" ? Theme.accent : Theme.surfaceAlt

                            Text {
                                anchors.centerIn: parent
                                text: "⚙"
                                color: ShellState.activePopup === "settings" ? Theme.base : Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.toggle("settings")
                            }
                        }
                    }
                }
            }

            MediaPopup { targetScreen: modelData }
           DashboardPopup { targetScreen: modelData }
            ControlCenter { targetScreen: modelData }
            SettingsWindow { targetScreen: modelData }
            AppLauncher { targetScreen: modelData }
            DockPanel { targetScreen: modelData }
        }
    }
}
