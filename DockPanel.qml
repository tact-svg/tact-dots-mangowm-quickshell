import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: dockWin
    required property var targetScreen
    screen: targetScreen
    visible: ShellState.dockEnabled && ShellState.pinnedApps.length > 0
    anchors { bottom: true }
    margins { bottom: 10 }
    implicitWidth: dockRow.implicitWidth + 24
    implicitHeight: 52
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    Rectangle {
        anchors.fill: parent; radius: Math.max(14, Theme.pillRadius)
        color: Theme.withAlpha(Theme.surface, Theme.popupOpacity); border.color: Theme.border; border.width: 1
        RowLayout {
            id: dockRow; anchors.centerIn: parent; spacing: 8
            Repeater {
                model: ShellState.pinnedApps
                delegate: Rectangle {
                    required property string modelData
                    readonly property var entry: DesktopEntries?.byId ? DesktopEntries.byId(modelData) : null
                    visible: entry !== null; width: 38; height: 38; radius: 10
                    color: dockMouse.containsMouse ? Theme.surfaceAlt : Theme.base
                    border.color: dockMouse.containsMouse ? Theme.accent : Theme.border; border.width: 1
                    Image { anchors.centerIn: parent; width: 22; height: 22; sourceSize: Qt.size(22, 22); asynchronous: true; source: entry && entry.icon ? Quickshell.iconPath(entry.icon, true) : "" }
                    MouseArea {
                        id: dockMouse; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => { if (!entry) return; if (mouse.button === Qt.RightButton) ShellState.togglePin(entry.id); else if (typeof entry.execute === "function") entry.execute(); else if (entry.command && entry.command.length > 0) Quickshell.execDetached({ command: entry.command, workingDirectory: entry.workingDirectory || "" }) }
                    }
                }
            }
        }
    }
}
