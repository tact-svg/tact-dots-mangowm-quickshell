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
property string activeAppId: ""
property bool hasOpenWindows: false
property int runningAppsRevision: 0
property var runningApps: ({})
property var appTagMap: ({})

function switchTag(tagNum) {
   Quickshell.execDetached(["mmsg", "-s", "-t", String(tagNum)]);
}

function nextLayout() {
   Quickshell.execDetached(["mmsg", "-s", "-d", "switch_layout,1"]);
}

function normId(raw) {
   if (!raw) return "";
   return String(raw).trim().toLowerCase().replace(/\.desktop$/, "");
}

function currentTag() {
   for (let i = 0; i < 9; i++) {
       if ((root.activeTagMask & (1 << i)) !== 0) return i + 1;
   }
   return 1;
}

function clearTagApps(tagNum) {
   const nextApps = ({});
   const nextTags = ({});
   for (const k in root.runningApps) {
       if (root.appTagMap[k] !== tagNum) {
           nextApps[k] = root.runningApps[k];
           if (root.appTagMap[k]) nextTags[k] = root.appTagMap[k];
       }
   }
   root.runningApps = nextApps;
   root.appTagMap = nextTags;
}

function markOpen(rawAppId) {
   const full = normId(rawAppId);
   if (!full || full === "~") return;
   const shortName = full.split(".").pop();
   const tag = currentTag();

   const r = Object.assign({}, root.runningApps);
   r[full] = true;
   if (shortName) r[shortName] = true;
   root.runningApps = r;

   const m = Object.assign({}, root.appTagMap);
   m[full] = tag;
   if (shortName) m[shortName] = tag;
   root.appTagMap = m;

   root.runningAppsRevision += 1;
}

function isAppOpen(appId) {
   const _rev = root.runningAppsRevision;
   const full = normId(appId);
   if (!full) return false;
   const shortName = full.split(".").pop();
   const activeFull = normId(root.activeAppId);
   const activeShort = activeFull.split(".").pop();
   if (root.hasOpenWindows && activeFull && (activeFull === full || activeFull === shortName || activeShort === full || (shortName && activeShort === shortName))) {
       return true;
   }
   return Boolean(root.runningApps[full] || (shortName && root.runningApps[shortName]));
}

function focusApp(appId) {
   const full = normId(appId);
   if (!full) return false;
   const shortName = full.split(".").pop();
   const tag = root.appTagMap[full] || (shortName ? root.appTagMap[shortName] : 0);
   if (tag >= 1 && tag <= 9) {
       switchTag(tag);
       return true;
   }
   return false;
}

Process {
   id: watcher
   command: ["mmsg", "-w", "-tlc"]
   running: true
   stdout: SplitParser {
       splitMarker: "\n"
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
                       const openNow = (!isNaN(clients) && clients > 0);
                       root.hasOpenWindows = openNow;
                       if (!openNow) {
                           root.activeAppId = "";
                           root.clearTagApps(idx);
                           root.runningAppsRevision += 1;
                       } else if (root.activeAppId.length > 0) {
                           root.markOpen(root.activeAppId);
                       }
                   } else {
                       root.activeTagMask &= ~bit;
                   }
                   if (clients > 0) {
                       root.occupiedTagMask |= bit;
                   } else {
                       root.occupiedTagMask &= ~bit;
                       root.clearTagApps(idx);
                       root.runningAppsRevision += 1;
                   }
                   if (state === 2) root.urgentTagMask |= bit;
                   else root.urgentTagMask &= ~bit;
               }
           } else if (key === "layout") {
               root.layout = parts.slice(2).join(" ");
           } else if (key === "title") {
               root.activeTitle = parts.slice(2).join(" ").trim();
           } else if (key === "appid") {
               const appText = parts.slice(2).join(" ").trim();
               if (appText.length > 0 && appText !== "~") {
                   root.activeAppId = appText;
                   root.hasOpenWindows = true;
                   root.markOpen(appText);
               } else {
                   root.activeAppId = "";
                   root.runningAppsRevision += 1;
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
