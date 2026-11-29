import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: dockWin
    required property var targetScreen
    screen: targetScreen

    readonly property bool hasApps: ShellState.dockEnabled && ShellState.pinnedApps.length > 0
    readonly property string mode: ShellState.dockMode
    readonly property bool hoverActive: edgeHover.hovered || dockCardHover.hovered || dockHideGraceTimer.running

    readonly property bool dockShouldShow: {
        if (!hasApps) return false;
        if (mode === "autohide") return hoverActive;
        if (mode === "smarthide") return hoverActive || !MangoIpc.hasOpenWindows;
        return true;
    }

    onDockShouldShowChanged: { if (!dockShouldShow) dockHideGraceTimer.stop(); }

    Timer { id: dockHideGraceTimer; interval: 220; repeat: false }

    visible: hasApps
    anchors { bottom: true }
    margins { bottom: dockShouldShow ? 10 : 0 }
    implicitWidth: Math.max(240, dockRow.implicitWidth + (dockShouldShow ? 24 : 48))
    implicitHeight: dockShouldShow ? 52 : 6
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    HoverHandler {
        id: edgeHover
        enabled: dockWin.hasApps && dockWin.mode !== "always"
        onHoveredChanged: dockHideGraceTimer.restart()
    }

    Item {
        anchors.fill: parent
        clip: true

        Rectangle {
            id: dockCard
            anchors.horizontalCenter: parent.horizontalCenter
            y: dockWin.dockShouldShow ? 0 : parent.height + 12
            width: dockRow.implicitWidth + 24
            height: 52
            radius: Math.max(14, Theme.pillRadius)
            color: Theme.withAlpha(Theme.surface, Theme.popupOpacity)
            border.color: Theme.border
            border.width: 1

            Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

            HoverHandler {
                id: dockCardHover
                enabled: dockWin.hasApps && dockWin.mode !== "always"
                onHoveredChanged: dockHideGraceTimer.restart()
            }

            RowLayout {
                id: dockRow
                anchors.centerIn: parent
                spacing: 8

                Repeater {
                    model: ShellState.pinnedApps
                    delegate: Rectangle {
                        required property string modelData
                        readonly property var entry: DesktopEntries?.byId ? DesktopEntries.byId(modelData) : null
                        visible: entry !== null
                        width: 38; height: 38; radius: 10
                        color: dockMouse.containsMouse ? Theme.surfaceAlt : Theme.base
                        border.color: dockMouse.containsMouse ? Theme.accent : Theme.border
                        border.width: 1

                        Image {
                            anchors.centerIn: parent; width: 22; height: 22
                            sourceSize: Qt.size(22, 22); asynchronous: true
                            source: entry && entry.icon ? Quickshell.iconPath(entry.icon, true) : ""
                        }

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 2
                            width: 5; height: 5; radius: 3
                            color: "#ffffff"
                            z: 2
                            visible: MangoIpc.isAppOpen(entry && entry.id ? entry.id : modelData)
                        }

                        MouseArea {
                            id: dockMouse; anchors.fill: parent; hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                if (!entry) return;
                                if (mouse.button === Qt.RightButton) ShellState.togglePin(entry.id);
                                else if (MangoIpc.focusApp(entry && entry.id ? entry.id : modelData)) {}
                                else if (typeof entry.execute === "function") entry.execute();
                                else if (entry.command && entry.command.length > 0) Quickshell.execDetached({ command: entry.command, workingDirectory: entry.workingDirectory || "" });
                            }
                        }
                    }
                }
            }
        }
    }
}
