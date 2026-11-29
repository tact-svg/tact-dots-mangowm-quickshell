import json, re, subprocess, time

subprocess.run(["rfkill", "unblock", "bluetooth"], capture_output=True, text=True, timeout=3)
subprocess.run(["bluetoothctl", "power", "on"], capture_output=True, text=True, timeout=3)

proc = subprocess.Popen(
    ["bluetoothctl"],
    stdin=subprocess.PIPE,
    stdout=subprocess.PIPE,
    stderr=subprocess.STDOUT,
    text=True
)
raw_out = ""
try:
    proc.stdin.write("scan on\n")
    proc.stdin.flush()
    time.sleep(4.0)
    proc.stdin.write("devices\nscan off\nquit\n")
    proc.stdin.flush()
    raw_out, _ = proc.communicate(timeout=4)
except Exception:
    proc.kill()

devs_out = subprocess.run(["bluetoothctl", "devices"], capture_output=True, text=True, timeout=4).stdout
pair_out = subprocess.run(["bluetoothctl", "devices", "Paired"], capture_output=True, text=True, timeout=4).stdout
conn_out = subprocess.run(["bluetoothctl", "devices", "Connected"], capture_output=True, text=True, timeout=4).stdout

conn_macs = {ln.split()[1].upper() for ln in conn_out.splitlines() if len(ln.split()) >= 2}
by_mac = {}

for blob in (raw_out, pair_out, devs_out, conn_out):
    for ln in blob.splitlines():
        clean = re.sub(r"\x1b\[[0-9;]*[A-Za-z]", "", ln)
        m = re.search(r"Device\s+([0-9A-Fa-f:]{17})\s+(.*)", clean)
        if m:
            mac = m.group(1).strip().upper()
            name = m.group(2).strip()
            if name and name.replace("-", ":") != mac:
                by_mac[mac] = {"mac": mac, "name": name, "connected": mac in conn_macs}
            else:
                by_mac.setdefault(mac, {"mac": mac, "name": name or mac, "connected": mac in conn_macs})

items = list(by_mac.values())
items.sort(key=lambda x: (0 if x["connected"] else 1, x["name"].lower()))
print(json.dumps(items))
