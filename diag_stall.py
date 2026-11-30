"""Why has creation stopped? Disk, memory, host logs, newest attempt kinds."""
import glob
import json
import os
import subprocess

ROOT = r"C:\px-signup"

# disk
total, used, free = (lambda t: (t, None, None))(0)
try:
    import shutil
    du = shutil.disk_usage("C:\\")
    print(f"disk: total={du.total/2**30:.1f}GB free={du.free/2**30:.1f}GB "
          f"used={du.used/du.total*100:.1f}%")
except Exception as e:
    print("disk:", e)

# memory
try:
    out = subprocess.run(["wmic", "OS", "get", "FreePhysicalMemory,TotalVisibleMemorySize",
                          "/format:list"], capture_output=True, text=True, timeout=15).stdout
    vals = dict(l.split("=", 1) for l in out.splitlines() if "=" in l)
    free_mb = int(vals.get("FreePhysicalMemory", 0)) // 1024
    total_mb = int(vals.get("TotalVisibleMemorySize", 1)) // 1024
    print(f"mem: free={free_mb}MB of {total_mb}MB ({free_mb/total_mb*100:.0f}% free)")
except Exception as e:
    print("mem:", e)

# newest jsonl attempts
rows = []
with open(os.path.join(ROOT, "cdp_live.jsonl"), encoding="utf-8", errors="replace") as f:
    for line in f:
        line = line.strip()
        if line:
            try:
                rows.append(json.loads(line))
            except Exception:
                pass
print(f"\nattempt rows: {len(rows)}")
for r in rows[-8:]:
    print(f"  slot={r.get('slot')} kind={r.get('kind')} dur={r.get('dur_s')} "
          f"user={r.get('user')!r} exit={r.get('exit')}")

# host logs: newest 3 by mtime, last error lines
logs = sorted(glob.glob(os.path.join(ROOT, "live_*_host.log")), key=os.path.getmtime,
              reverse=True)[:3]
print("\nhost logs:")
for lg in logs:
    print(f"  {os.path.basename(lg)}  {os.path.getsize(lg)} bytes")
    try:
        lines = open(lg, encoding="utf-8", errors="replace").read().splitlines()
        tail = [l for l in lines if l.strip()][-6:]
        for t in tail:
            print("    " + t[:140])
    except Exception as e:
        print("    read failed:", e)

# is there a driver log with the real reason?
for name in ("driver.log", "cdp_loop.log"):
    p = os.path.join(ROOT, name)
    if os.path.exists(p):
        print(f"\n{name} tail:")
        for l in open(p, encoding="utf-8", errors="replace").read().splitlines()[-6:]:
            print("  " + l[:140])
