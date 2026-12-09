"""Count created rows after HH:MM today, and list their timestamps."""
import json
import sys
import time

hhmm = sys.argv[1] if len(sys.argv) > 1 else "13:00"
h, m = (int(x) for x in hhmm.split(":"))
now = time.localtime()
cutoff = time.mktime((now.tm_year, now.tm_mon, now.tm_mday, h, m, 0, 0, 0, -1))

ts = []
for ln in open(r"C:\px-signup\cdp_live.jsonl", encoding="utf-8", errors="replace"):
    ln = ln.strip()
    if not ln:
        continue
    try:
        r = json.loads(ln)
    except Exception:
        continue
    if r.get("kind") != "created":
        continue
    t = r.get("ts") or 0
    if t >= cutoff:
        ts.append(t)
ts.sort()
print(f"created after {hhmm}: {len(ts)}")
if ts:
    print("times:", ", ".join(time.strftime("%H:%M:%S", time.localtime(t)) for t in ts[:40]))
    print("first:", time.strftime("%H:%M:%S", time.localtime(ts[0])),
          "last:", time.strftime("%H:%M:%S", time.localtime(ts[-1])))
