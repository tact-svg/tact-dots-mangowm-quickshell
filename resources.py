import json, shutil, time

def read_cpu():
    with open("/proc/stat") as f:
        parts = [int(x) for x in f.readline().split()[1:]]
    idle = parts[3] + (parts[4] if len(parts) > 4 else 0)
    return sum(parts), idle

t1, i1 = read_cpu()
time.sleep(0.15)
t2, i2 = read_cpu()
dt = max(1, t2 - t1)
di = max(0, i2 - i1)
cpu = round((dt - di) * 100 / dt)

mem = {}
with open("/proc/meminfo") as f:
    for ln in f:
        sp = ln.split()
        if len(sp) >= 2:
            mem[sp[0].rstrip(":")] = int(sp[1])

tot = mem.get("MemTotal", 1)
avail = mem.get("MemAvailable", 0)
used = max(0, tot - avail)
mem_pct = round(used * 100 / tot)
mem_str = "%.1f / %.1f GiB" % (used / 1048576.0, tot / 1048576.0)

du = shutil.disk_usage("/")
disk_pct = round(du.used * 100 / max(1, du.total))

print(json.dumps({"cpu": cpu, "mem_pct": mem_pct, "mem_str": mem_str, "disk_pct": disk_pct}))
