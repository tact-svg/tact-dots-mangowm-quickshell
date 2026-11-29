import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris

PanelWindow {
    /* POPUP_ANIM_BLOCK */
    readonly property bool popupTargetOpen: ShellState.activePopup === "media"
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


    id: mediaWin
    required property var targetScreen
    screen: targetScreen
    visible: popupShown

    anchors { top: true; left: true; right: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property var players: Mpris.players?.values ?? []
    readonly property var activePlayer: players.length > 0
        ? (players.find(p => p.isPlaying) ?? players[0])
        : null

    MouseArea { anchors.fill: parent; onClicked: ShellState.close() }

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
        anchors.horizontalCenter: parent.horizontalCenter
        width: 380
        height: 152
        radius: Math.max(14, Theme.pillRadius)
        color: Theme.withAlpha(Theme.surface, Theme.popupOpacity)
        border.color: Theme.border
        border.width: 1

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Rectangle {
                    width: 68; height: 68; radius: 10
                    color: Theme.base
                    border.color: Theme.border; border.width: 1
                    clip: true

                    Image {
                        anchors.fill: parent
                        source: mediaWin.activePlayer?.trackArtUrl ?? ""
                        visible: source.toString().length > 0
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !mediaWin.activePlayer || !(mediaWin.activePlayer.trackArtUrl ?? "").length
                        text: "♪"
                        color: Theme.accent
                        font.family: Theme.fontFamily; font.pixelSize: 22; font.bold: true
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3

                    Text {
                        Layout.fillWidth: true; elide: Text.ElideRight
                        text: mediaWin.activePlayer?.trackTitle || "Nothing Playing"
                        color: Theme.text
                        font.family: Theme.fontFamily; font.pixelSize: 14; font.bold: true
                    }

                    Text {
                        Layout.fillWidth: true; elide: Text.ElideRight
                        text: mediaWin.activePlayer?.trackArtist || "Start an MPRIS player (mpv, Spotify, browser)"
                        color: Theme.subtext
                        font.family: Theme.fontFamily; font.pixelSize: 12
                    }

                    Text {
                        visible: mediaWin.players.length > 0
                        text: "Player: " + (mediaWin.activePlayer?.identity ?? "Media")
                        color: Theme.accent
                        font.family: Theme.fontFamily; font.pixelSize: 11
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true; height: 34; radius: 9
                    color: Theme.surfaceAlt
                    opacity: (mediaWin.activePlayer?.canGoPrevious ?? false) ? 1.0 : 0.45
                    Text { anchors.centerIn: parent; text: "Prev"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { if (mediaWin.activePlayer?.canGoPrevious) mediaWin.activePlayer.previous(); }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true; height: 34; radius: 9
                    color: Theme.accent
                    opacity: (mediaWin.activePlayer?.canTogglePlaying ?? false) ? 1.0 : 0.45
                    Text {
                        anchors.centerIn: parent
                        text: (mediaWin.activePlayer?.isPlaying ?? false) ? "Pause" : "Play"
                        color: Theme.base; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { if (mediaWin.activePlayer?.canTogglePlaying) mediaWin.activePlayer.togglePlaying(); }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true; height: 34; radius: 9
                    color: Theme.surfaceAlt
                    opacity: (mediaWin.activePlayer?.canGoNext ?? false) ? 1.0 : 0.45
                    Text { anchors.centerIn: parent; text: "Next"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; font.bold: true }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: { if (mediaWin.activePlayer?.canGoNext) mediaWin.activePlayer.next(); }
                    }
                }
            }
        }
    }
}
