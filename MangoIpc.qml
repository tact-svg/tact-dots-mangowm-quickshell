pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
id: root

property int activeTagMask: 1
property int occupiedTagMask: 0
property int urgentTagMask: 0
property string layout: "T"
property string activeTitle: ""
property bool hasOpenWindows: false

function switchTag(tagNum) {
    Quickshell.execDetached(["mmsg", "-s", "-t", String(tagNum)]);
}

function nextLayout() {
    Quickshell.execDetached(["mmsg", "-s", "-d", "switch_layout,1"]);
}

Process {
    id: watcher
    command: ["mmsg", "-w", "-tlc"]
    running: true
    stdout: SplitParser {
        splitMarker: "
"
        onRead: line => {
            const parts = line.trim().split(/\s+/);
            if (parts.length < 3) return;
            const key = parts[1];
            if (key === "tag" && parts.length >= 6) {
                const idx = parseInt(parts[2], 10);
                const state = parseInt(parts[3], 10);
                const clients = parseInt(parts[4], 10);
                if (!isNaN(idx) && idx >= 1 && idx <= 9) {
                    const bit = 1 << (idx - 1);
                    if (state === 1) {
                        root.activeTagMask |= bit;
                        root.hasOpenWindows = (!isNaN(clients) && clients > 0);
                    } else {
                        root.activeTagMask &= ~bit;
                    }

                    if (clients > 0) root.occupiedTagMask |= bit;
                    else root.occupiedTagMask &= ~bit;

                    if (state === 2) root.urgentTagMask |= bit;
                    else root.urgentTagMask &= ~bit;
                }
            } else if (key === "layout") {
                root.layout = parts.slice(2).join(" ");
            } else if (key === "title") {
                const titleText = parts.slice(2).join(" ").trim();
                root.activeTitle = titleText;
            } else if (key === "appid") {
                const appText = parts.slice(2).join(" ").trim();
                if (appText.length > 0 && appText !== "~") {
                    root.hasOpenWindows = true;
                }
            }
        }
    }
}

Timer {
    interval: 2000
    running: true
    repeat: true
    onTriggered: {
        if (!watcher.running) watcher.running = true;
    }
}
}
