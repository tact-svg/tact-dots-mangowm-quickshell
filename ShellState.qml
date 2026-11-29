pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string activePopup: ""
   property bool dockEnabled: false
    property string dockMode: "always"
   property var pinnedApps: []

    property string uptimeText: "up ..."
    property var wallpapers: []

    property bool wifiEnabled: true
    property string wifiSsid: ""
    property var wifiNetworks: []
    property bool wifiScanning: false
    property string wifiStatusMsg: ""

    property bool btEnabled: false
    property var btDevices: []
    property bool btScanning: false
    property string btStatusMsg: ""

    property int brightnessPct: 100

    property int cpuPct: 0
    property int memPct: 0
    property string memDetail: "0 / 0 GiB"
    property int diskPct: 0

    readonly property string homeDir: Quickshell.env("HOME")
    readonly property string configFile: homeDir + "/.config/quickshell/settings.json"

    function toggle(name) {
        console.log("activePopup now:", activePopup === name ? "" : name)
        activePopup = (activePopup === name) ? "" : name;
        if (activePopup === "settings") {
            scanWallpapers();
            refreshSystemStatus();
            scanWifi();
            scanBluetooth();
        } else if (activePopup === "dashboard") {
            refreshResources();
        }
    }

    function isPinned(appId) {
        if (!appId) return false;
        return (pinnedApps || []).indexOf(appId) !== -1;
    }

    function setDockMode(mode) { if (["always","autohide","smarthide"].indexOf(mode)!==-1) { dockMode = mode; saveSettings(); } }

    function togglePin(appId) {
        if (!appId) return;
        const cur = Array.from(pinnedApps || []);
        const idx = cur.indexOf(appId);
        if (idx >= 0) cur.splice(idx, 1);
        else cur.push(appId);
        pinnedApps = cur;
        saveSettings();
    }

    function close() {
        activePopup = "";
    }

    function saveSettings() {
        const data = {
            accent: Theme.accent.toString(),
            barOpacity: Theme.barOpacity,
            popupOpacity: Theme.popupOpacity,
            blurEnabled: Theme.blurEnabled,
            barHeight: Theme.barHeight,
            pillRadius: Theme.pillRadius,
            barMarginTop: Theme.barMarginTop,
            barMarginSide: Theme.barMarginSide,
            showWorkspaces: Theme.showWorkspaces,
            tagCount: Theme.tagCount,
            showLayout: Theme.showLayout,
            showTitle: Theme.showTitle,
            showTray: Theme.showTray,
            showWifi: Theme.showWifi,
            showBluetooth: Theme.showBluetooth,
            showBrightness: Theme.showBrightness,
            showAudio: Theme.showAudio,
            showBattery: Theme.showBattery,
            wallpaperPath: Theme.wallpaperPath,
           dockEnabled: dockEnabled,
            dockMode: dockMode,
           pinnedApps: pinnedApps
        };
        saverProc.command = ["python3", "-c",
            "import sys, pathlib; pathlib.Path(sys.argv[1]).write_text(sys.argv[2])",
            configFile, JSON.stringify(data, null, 2)];
        saverProc.running = true;
    }

    function applyWallpaper(path) {
        if (!path) return;
        Theme.wallpaperPath = path;
        saveSettings();
        Quickshell.execDetached(["sh", "-c", "pkill -x swaybg 2>/dev/null; sleep 0.05; exec swaybg -i \"$1\" -m fill", "sh", path]);
    }

    function openFileManager() {
        Quickshell.execDetached(["sh", "-c", "for fm in nautilus dolphin thunar pcmanfm nemo; do command -v \"$fm\" >/dev/null 2>&1 && exec \"$fm\"; done; exec xdg-open \"$HOME\""]);
    }

    function setBrightness(pct) {
        const clamped = Math.max(1, Math.min(100, Math.round(pct)));
        root.brightnessPct = clamped;
        brightSetProc.command = ["brightnessctl", "-q", "set", clamped + "%"];
        brightSetProc.running = true;
    }

    function toggleWifi() {
        const next = !root.wifiEnabled;
        root.wifiEnabled = next;
        wifiToggleProc.command = ["nmcli", "radio", "wifi", next ? "on" : "off"];
        wifiToggleProc.running = true;
    }

    function scanWifi() {
        root.wifiScanning = true;
        wifiScanProc.running = false;
        wifiScanProc.running = true;
    }

    function connectWifi(ssid, password) {
        if (!ssid) return;
        root.wifiStatusMsg = "Connecting to " + ssid + "...";
        wifiConnectProc.running = false;
        if (password && password.length > 0) {
            wifiConnectProc.command = ["nmcli", "dev", "wifi", "connect", ssid, "password", password];
        } else {
            wifiConnectProc.command = ["nmcli", "dev", "wifi", "connect", ssid];
        }
        wifiConnectProc.running = true;
    }

    function toggleBluetooth() {
        const next = !root.btEnabled;
        root.btEnabled = next;
        btToggleProc.command = ["bluetoothctl", "power", next ? "on" : "off"];
        btToggleProc.running = true;
    }

    function scanBluetooth() {
        root.btScanning = true;
        btScanProc.running = false;
        btScanProc.running = true;
    }

    function connectBluetooth(mac, currentlyConnected) {
        if (!mac) return;
        root.btStatusMsg = currentlyConnected ? "Disconnecting..." : "Connecting...";
        btActionProc.running = false;
        if (currentlyConnected) {
            btActionProc.command = ["bluetoothctl", "disconnect", mac];
        } else {
            btActionProc.command = ["sh", "-c", "printf \"trust %s\npair %s\nconnect %s\n\" \"$1\" \"$1\" \"$1\" | bluetoothctl", "sh", mac];
        }
        btActionProc.running = true;
    }

    function applyBlur(enabled) {
        Theme.blurEnabled = enabled;
        saveSettings();
        const rule = enabled ? "layerrule=layer_name:^quickshell.*,blur:1\n" : "";
        blurProc.command = ["python3", "-c",
            "import os, sys, pathlib; d = pathlib.Path(os.path.expanduser(\"~/.config/mango\")); " +
            "d.mkdir(parents=True, exist_ok=True); " +
            "(d / \"quickshell-blur.conf\").write_text(sys.argv[1])",
            rule];
        blurProc.running = true;
        Quickshell.execDetached(["mmsg", "-s", "-d", "reload_config"]);
    }

    function scanWallpapers() { scanProc.running = true; }
    function refreshSystemStatus() { statusProc.running = true; }
    function refreshResources() { resProc.running = true; }

    Process { id: saverProc }
    Process { id: brightSetProc }
    Process { id: wifiToggleProc; onExited: { root.refreshSystemStatus(); root.scanWifi(); } }
    Process { id: btToggleProc; onExited: { root.refreshSystemStatus(); root.scanBluetooth(); } }
    Process { id: blurProc }

    Process {
        id: wifiScanProc
        command: ["python3", root.homeDir + "/.config/quickshell/scan_wifi.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.wifiScanning = false;
                try { root.wifiNetworks = JSON.parse(text.trim() || "[]"); } catch (e) {}
            }
        }
    }

    Process {
        id: wifiConnectProc
        stdout: StdioCollector {
            onStreamFinished: {
                const msg = text.trim();
                root.wifiStatusMsg = msg.length > 0 ? msg : "Connection updated";
                root.refreshSystemStatus();
                root.scanWifi();
            }
        }
    }

    Process {
        id: btScanProc
        command: ["python3", root.homeDir + "/.config/quickshell/scan_bt.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.btScanning = false;
                try { root.btDevices = JSON.parse(text.trim() || "[]"); } catch (e) {}
            }
        }
    }

    Process {
        id: btActionProc
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n").filter(Boolean);
                root.btStatusMsg = lines.length > 0 ? lines[lines.length - 1] : "Bluetooth updated";
                root.refreshSystemStatus();
                root.scanBluetooth();
            }
        }
    }

    Process {
        id: loaderProc
        command: ["python3", "-c",
            "import os, pathlib; p = pathlib.Path(os.path.expanduser(\"~/.config/quickshell/settings.json\")); " +
            "print(p.read_text() if p.exists() else \"{}\")"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text.trim() || "{}");
                    if (d.accent) Theme.accent = d.accent;
                    if (d.barOpacity !== undefined) Theme.barOpacity = d.barOpacity;
                    if (d.popupOpacity !== undefined) Theme.popupOpacity = d.popupOpacity;
                    if (d.blurEnabled !== undefined) Theme.blurEnabled = d.blurEnabled;
                    if (d.barHeight !== undefined) Theme.barHeight = d.barHeight;
                    if (d.pillRadius !== undefined) Theme.pillRadius = d.pillRadius;
                    if (d.barMarginTop !== undefined) Theme.barMarginTop = d.barMarginTop;
                    if (d.barMarginSide !== undefined) Theme.barMarginSide = d.barMarginSide;
                    if (d.showWorkspaces !== undefined) Theme.showWorkspaces = d.showWorkspaces;
                    if (d.tagCount !== undefined) Theme.tagCount = d.tagCount;
                    if (d.showLayout !== undefined) Theme.showLayout = d.showLayout;
                    if (d.showTitle !== undefined) Theme.showTitle = d.showTitle;
                    if (d.showTray !== undefined) Theme.showTray = d.showTray;
                    if (d.showWifi !== undefined) Theme.showWifi = d.showWifi;
                    if (d.showBluetooth !== undefined) Theme.showBluetooth = d.showBluetooth;
                    if (d.showBrightness !== undefined) Theme.showBrightness = d.showBrightness;
                    if (d.showAudio !== undefined) Theme.showAudio = d.showAudio;
                    if (d.showBattery !== undefined) Theme.showBattery = d.showBattery;
                    if (d.dockEnabled !== undefined) root.dockEnabled = Boolean(d.dockEnabled);
                    if (typeof d.dockMode === "string" && ["always","autohide","smarthide"].indexOf(d.dockMode)!==-1) root.dockMode = d.dockMode;
                   if (Array.isArray(d.pinnedApps)) root.pinnedApps = d.pinnedApps.filter(x => typeof x === "string" && x.length > 0);
                   if (d.wallpaperPath) {
                        Theme.wallpaperPath = d.wallpaperPath;
                        root.applyWallpaper(d.wallpaperPath);
                    }
                } catch (e) {}
                root.refreshSystemStatus();
            }
        }
    }

    Process {
        id: statusProc
        command: ["python3", "-c",
            "import json, subprocess; " +
            "wifi_on = False; ssid = \"\"; " +
            "try: " +
            "  r = subprocess.run([\"nmcli\", \"-t\", \"-e\", \"no\", \"-f\", \"DEVICE,TYPE,STATE,CONNECTION\", \"dev\"], capture_output=True, text=True, timeout=2); " +
            "  wifi_on = subprocess.run([\"nmcli\", \"radio\", \"wifi\"], capture_output=True, text=True, timeout=2).stdout.strip() == \"enabled\"; " +
            "  for ln in r.stdout.splitlines(): " +
            "    parts = ln.split(\":\"); " +
            "    if len(parts) >= 4 and parts[1] == \"wifi\" and parts[2] == \"connected\": ssid = parts[3]; break " +
            "except Exception: pass; " +
            "bt_on = False; " +
            "try: " +
            "  b = subprocess.run([\"bluetoothctl\", \"show\"], capture_output=True, text=True, timeout=2); " +
            "  bt_on = \"Powered: yes\" in b.stdout " +
            "except Exception: pass; " +
            "br_pct = 100; " +
            "try: " +
            "  cur = int(subprocess.check_output([\"brightnessctl\", \"g\"], text=True, timeout=2).strip()); " +
            "  mx = int(subprocess.check_output([\"brightnessctl\", \"m\"], text=True, timeout=2).strip()); " +
            "  br_pct = round(cur * 100 / mx) if mx > 0 else 100 " +
            "except Exception: pass; " +
            "print(json.dumps({\"wifi\": wifi_on, \"ssid\": ssid, \"bt\": bt_on, \"br\": br_pct}))"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const s = JSON.parse(text.trim() || "{}");
                    if (s.wifi !== undefined) root.wifiEnabled = s.wifi;
                    if (s.ssid !== undefined) root.wifiSsid = s.ssid;
                    if (s.bt !== undefined) root.btEnabled = s.bt;
                    if (s.br !== undefined) root.brightnessPct = s.br;
                } catch (e) {}
            }
        }
    }

    Process {
        id: resProc
        command: ["python3", root.homeDir + "/.config/quickshell/resources.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = JSON.parse(text.trim() || "{}");
                    if (r.cpu !== undefined) root.cpuPct = r.cpu;
                    if (r.mem_pct !== undefined) root.memPct = r.mem_pct;
                    if (r.mem_str !== undefined) root.memDetail = r.mem_str;
                    if (r.disk_pct !== undefined) root.diskPct = r.disk_pct;
                } catch (e) {}
            }
        }
    }

    Process {
        id: scanProc
        command: ["python3", "-c",
            "import os, json, pathlib; " +
            "roots = [pathlib.Path(os.path.expanduser(p)) for p in (\"~/Pictures/Wallpapers\", \"~/Pictures\", \"~/wallpapers\", \"/usr/share/backgrounds\")]; " +
            "exts = {\".png\", \".jpg\", \".jpeg\", \".webp\"}; " +
            "found = []; " +
            "[found.append(str(f)) for r in roots if r.exists() for f in r.rglob(\"*\") if f.suffix.lower() in exts and len(found) < 60]; " +
            "print(json.dumps(found))"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.wallpapers = JSON.parse(text.trim() || "[]"); } catch (e) {}
            }
        }
    }

    Process {
        id: uptimeProc
        command: ["uptime", "-p"]
        running: true
        stdout: StdioCollector { onStreamFinished: root.uptimeText = text.trim() }
    }

    Timer {
        interval: 2000; running: true; repeat: true
        onTriggered: { uptimeProc.running = true; root.refreshSystemStatus(); }
    }

    Timer {
        interval: 2000; running: root.activePopup === "dashboard" && !resProc.running; repeat: true
        onTriggered: root.refreshResources()
    }
}
