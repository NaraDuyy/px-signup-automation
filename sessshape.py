"""Was yesterday's pool the same one? Compare session-token shapes per day."""
import collections
import json
import re
import time

per = collections.defaultdict(collections.Counter)
samples = collections.defaultdict(list)
for ln in open(r"C:\px-signup\cdp_live.jsonl", encoding="utf-8", errors="replace"):
    ln = ln.strip()
    if not ln:
        continue
    try:
        r = json.loads(ln)
    except Exception:
        continue
    lt = time.localtime(r.get("ts") or 0)
    day = f"{lt.tm_mon:02d}-{lt.tm_mday:02d}"
    s = str(r.get("sess") or "")
    shape = f"len{len(s)}:" + ("hex8" if re.fullmatch(r"[0-9a-z]{8}", s) else
                              "hex6" if re.fullmatch(r"[0-9a-z]{6}", s) else
                              "num" if s.isdigit() else s[:3])
    per[day][shape] += 1
    if len(samples[day]) < 6 and s:
        samples[day].append(s)

for day in sorted(per)[-3:]:
    print("==", day, dict(per[day].most_common(4)), "e.g.", samples[day][:4])
