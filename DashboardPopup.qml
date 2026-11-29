import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    /* POPUP_ANIM_BLOCK */
    readonly property bool popupTargetOpen: ShellState.activePopup === "dashboard"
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
    color: "transparent"
            
    property int tabIndex: 0
    property date viewDate: new Date()

    function shiftMonth(delta) {
        viewDate = new Date(viewDate.getFullYear(), viewDate.getMonth() + delta, 1);
    }

    component ResourceBar: ColumnLayout {
        id: rb
        property string title: ""
        property string subtitle: ""
        property int pct: 0
        property color barColor: Theme.accent
        Layout.fillWidth: true
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            Text { text: rb.title; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true }
            Text { text: rb.subtitle; color: Theme.subtext; font.family: Theme.fontFamily; font.pixelSize: 11 }
            Item { Layout.fillWidth: true }
            Text { text: rb.pct + "%"; color: rb.barColor; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 10; radius: 5; color: Theme.base
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, rb.pct / 100))
                height: parent.height; radius: 5; color: rb.barColor
                Behavior on width { NumberAnimation { duration: 200 } }
            }
        }
    }

    SystemClock { id: nowClock; precision: SystemClock.Minutes }

    MouseArea {
        anchors.fill: parent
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

        anchors.top: parent.top
        anchors.topMargin: Theme.barHeight + Theme.barMarginTop + 8
        x: Math.round((parent.width - width) / 2)
        width: 450
        height: cardCol.implicitHeight + 32
        radius: 18
        color: Theme.withAlpha(Theme.surface, Theme.popupOpacity)
        border.color: Theme.border
        border.width: 1

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: cardCol
            anchors.fill: parent
            anchors.margins: 16
            spacing: 14

            // 3 Tabs: Dashboard | Calendar | Resources
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: ["Dashboard", "Calendar", "Resources"]
                    delegate: Rectangle {
                        required property int index
                        required property string modelData
                        Layout.fillWidth: true
                        height: 32
                        radius: 10
                        color: win.tabIndex === index ? Theme.accent : Theme.surfaceAlt

                        Text {
                            anchors.centerIn: parent
                            text: modelData
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                            color: win.tabIndex === index ? Theme.base : Theme.text
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                win.tabIndex = index;
                                if (index === 2) ShellState.refreshResources();
                            }
                        }
                    }
                }
            }

            // TAB 0: DASHBOARD
            ColumnLayout {
                visible: win.tabIndex === 0
                Layout.fillWidth: true
                spacing: 12

                Rectangle {
                    Layout.fillWidth: true
                    height: 82
                    radius: 14
                    color: Theme.base

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 2
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.formatDateTime(nowClock.date, "HH:mm")
                            font.family: Theme.fontFamily
                            font.pixelSize: 30
                            font.bold: true
                            color: Theme.accent
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.formatDateTime(nowClock.date, "dddd, d MMMM yyyy") + "  •  " + ShellState.uptimeText
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            color: Theme.subtext
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Repeater {
                        model: [
                            { label: "Terminal", cmd: ["kitty"] },
                            { label: "Files",    action: "files" },
                            { label: "Browser",  cmd: ["firefox"] },
                            { label: "Settings", action: "settings" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            height: 36; radius: 10; color: Theme.surfaceAlt
                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true; color: Theme.text
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.action === "settings") ShellState.activePopup = "settings";
                                    else if (modelData.action === "files") { ShellState.openFileManager(); ShellState.close(); }
                                    else { Quickshell.execDetached(modelData.cmd); ShellState.close(); }
                                }
                            }
                        }
                    }
                }
            }

            // TAB 1: CALENDAR
            ColumnLayout {
                visible: win.tabIndex === 1
                Layout.fillWidth: true
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Rectangle {
                        width: 28; height: 28; radius: 8; color: Theme.surfaceAlt
                        Text { anchors.centerIn: parent; text: "<"; color: Theme.text; font.pixelSize: 12; font.bold: true }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.shiftMonth(-1) }
                    }
                    Text {
                        Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                        text: Qt.formatDate(win.viewDate, "MMMM yyyy")
                        font.family: Theme.fontFamily; font.pixelSize: 14; font.bold: true; color: Theme.text
                    }
                    Rectangle {
                        width: 28; height: 28; radius: 8; color: Theme.surfaceAlt
                        Text { anchors.centerIn: parent; text: ">"; color: Theme.text; font.pixelSize: 12; font.bold: true }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.shiftMonth(1) }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true; columns: 7; rowSpacing: 4; columnSpacing: 4
                    Repeater {
                        model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
                        delegate: Text {
                            required property string modelData
                            Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                            text: modelData; font.family: Theme.fontFamily; font.pixelSize: 11; font.bold: true; color: Theme.subtext
                        }
                    }
                    Repeater {
                        model: 42
                        delegate: Rectangle {
                            required property int index
                            readonly property date firstDay: new Date(win.viewDate.getFullYear(), win.viewDate.getMonth(), 1)
                            readonly property int startOffset: (firstDay.getDay() + 6) % 7
                            readonly property date cellDate: new Date(win.viewDate.getFullYear(), win.viewDate.getMonth(), 1 - startOffset + index)
                            readonly property bool inMonth: cellDate.getMonth() === win.viewDate.getMonth()
                            readonly property bool isToday: cellDate.toDateString() === nowClock.date.toDateString()
                            Layout.fillWidth: true; height: 28; radius: 8
                            color: isToday ? Theme.accent : "transparent"
                            Text {
                                anchors.centerIn: parent; text: cellDate.getDate()
                                font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: isToday
                                color: isToday ? Theme.base : (inMonth ? Theme.text : Theme.border)
                            }
                        }
                    }
                }
            }

            // TAB 2: RESOURCES
            ColumnLayout {
                visible: win.tabIndex === 2
                Layout.fillWidth: true
                spacing: 12

                ResourceBar {
                    title: "CPU"
                    subtitle: "Processor load"
                    pct: ShellState.cpuPct
                    barColor: Theme.blue
                }

                ResourceBar {
                    title: "Memory"
                    subtitle: ShellState.memDetail
                    pct: ShellState.memPct
                    barColor: Theme.accent
                }

                ResourceBar {
                    title: "Storage (/)"
                    subtitle: "Root filesystem"
                    pct: ShellState.diskPct
                    barColor: Theme.green
                }
            }
        }
    }
}
