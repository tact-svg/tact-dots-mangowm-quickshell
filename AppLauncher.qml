import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    /* POPUP_ANIM_BLOCK */
    readonly property bool popupTargetOpen: ShellState.activePopup === "launcher"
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


    id: launcherWin
    required property var targetScreen
    screen: targetScreen
    visible: popupShown

    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    property string query: ""
    property var selectedEntry: null

    readonly property var allApps: {
        const raw = DesktopEntries?.applications?.values ?? []
        const list = Array.from(raw).filter(a => a && !a.noDisplay && a.name)
        const q = query.trim().toLowerCase()
        const filtered = !q ? list : list.filter(a =>
            (a.name ?? "").toLowerCase().includes(q) ||
            (a.genericName ?? "").toLowerCase().includes(q) ||
            (a.comment ?? "").toLowerCase().includes(q) ||
            ((a.keywords ?? []).join(" ")).toLowerCase().includes(q)
        )
        return filtered.sort((a, b) => (a.name ?? "").localeCompare(b.name ?? ""))
    }

    onVisibleChanged: {
        if (visible) {
            query = ""
            selectedEntry = null
            searchInput.text = ""
            Qt.callLater(() => searchInput.forceActiveFocus())
        } else {
            selectedEntry = null
        }
    }

    function launchApp(app) {
        if (!app) return
        if (typeof app.execute === "function") {
            app.execute()
        } else if (app.command && app.command.length > 0) {
            Quickshell.execDetached({
                command: app.command,
                workingDirectory: app.workingDirectory || ""
            })
        }
        ShellState.close()
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: ShellState.close()
    }

    Rectangle {

        /* POPUP_CARD_ANIM */
        opacity: popupTargetOpen ? 1.0 : 0.0
        scale: popupTargetOpen ? 1.0 : 0.96
        transform: Translate { y: popupTargetOpen ? 0 : -6 }
        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        id: panel
        anchors.top: parent.top
        anchors.topMargin: Theme.barHeight + Theme.barMarginTop + 8
        anchors.left: parent.left
        anchors.leftMargin: 16
        width: 460
        height: 440
        radius: Math.max(14, Theme.pillRadius)
        color: Theme.withAlpha(Theme.surface, Theme.popupOpacity)
        border.color: Theme.border
        border.width: 1

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: launcherWin.selectedEntry = null
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            Rectangle {
                Layout.fillWidth: true
                height: 36
                radius: 10
                color: Theme.base
                border.color: searchInput.activeFocus ? Theme.accent : Theme.border
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Text {
                        text: "🔍"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                    }

                    TextInput {
                        id: searchInput
                        Layout.fillWidth: true
                        color: Theme.text
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.base
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        clip: true
                        onTextChanged: launcherWin.query = text
                        Keys.onEscapePressed: ShellState.close()
                        Keys.onReturnPressed: {
                            if (launcherWin.allApps.length > 0)
                                launcherWin.launchApp(launcherWin.allApps[0])
                        }
                    }

                    Text {
                        visible: searchInput.text.length === 0
                        text: "Search apps..."
                        color: Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                }
            }

            Rectangle {
                visible: launcherWin.selectedEntry !== null
                Layout.fillWidth: true
                radius: 10
                color: Theme.surfaceAlt
                border.color: Theme.accent
                border.width: 1
                implicitHeight: menuCol.implicitHeight + 12

                ColumnLayout {
                    id: menuCol
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 4

                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: launcherWin.selectedEntry ? (launcherWin.selectedEntry.name ?? "") : ""
                        color: Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.bold: true
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Rectangle {
                            Layout.fillWidth: true
                            height: 28
                            radius: 7
                            color: Theme.base
                            Text {
                                anchors.centerIn: parent
                                text: "Open"
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: launcherWin.launchApp(launcherWin.selectedEntry)
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 28
                            radius: 7
                            color: Theme.accent
                            readonly property bool isPinned: launcherWin.selectedEntry ? ShellState.isPinned(launcherWin.selectedEntry.id) : false
                            Text {
                                anchors.centerIn: parent
                                text: parent.isPinned ? "Unpin from Dock" : "Pin to Dock"
                                color: Theme.base
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.bold: true
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (!launcherWin.selectedEntry) return
                                    ShellState.togglePin(launcherWin.selectedEntry.id)
                                    launcherWin.selectedEntry = null
                                }
                            }
                        }
                    }
                }
            }

            ListView {
                id: appList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                model: launcherWin.allApps

                delegate: Rectangle {
                    required property var modelData
                    width: appList.width
                    height: 44
                    radius: 9
                    color: itemMouse.containsMouse ? Theme.surfaceAlt : "transparent"
                    readonly property bool pinned: ShellState.isPinned(modelData.id)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 10
                        spacing: 10

                        Image {
                            width: 24
                            height: 24
                            sourceSize: Qt.size(24, 24)
                            asynchronous: true
                            source: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""
                            visible: source.toString().length > 0
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: modelData.name ?? ""
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 13
                                font.bold: true
                            }
                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                visible: (modelData.comment || modelData.genericName || "").length > 0
                                text: modelData.comment || modelData.genericName || ""
                                color: Theme.subtext
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                            }
                        }

                        Text {
                            visible: pinned
                            text: "PINNED"
                            color: Theme.accent
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.bold: true
                        }
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                launcherWin.selectedEntry = (launcherWin.selectedEntry === modelData) ? null : modelData
                            } else {
                                launcherWin.launchApp(modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
