import json, subprocess

subprocess.run(["nmcli", "dev", "wifi", "rescan"], capture_output=True, text=True, timeout=4)
res = subprocess.run(["nmcli", "-t", "-e", "no", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list"], capture_output=True, text=True, timeout=5)

seen = {}
nets = []
for ln in res.stdout.splitlines():
    parts = ln.split(":")
    if len(parts) < 2:
        continue
    in_use = parts[0].strip() in ("*", "yes")
    ssid = parts[1].strip()
    if not ssid or ssid == "--" or ssid in seen:
        continue
    seen[ssid] = True
    sig = parts[2].strip() if len(parts) > 2 and parts[2].strip() else "0"
    sec = parts[3].strip() if len(parts) > 3 and parts[3].strip() else "Open"
    nets.append({"inUse": in_use, "ssid": ssid, "signal": sig, "security": sec})

nets.sort(key=lambda x: (0 if x["inUse"] else 1, -(int(x["signal"]) if x["signal"].isdigit() else 0)))
print(json.dumps(nets))
