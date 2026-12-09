"""What an 80 s cap would actually cut: created attempts in duration bins."""
import re
import statistics as st
from collections import Counter, deque

path = r"C:\px-signup\cdp_live.log"
pat = re.compile(r"w(\d+):\s+(\w+)\s+([\d.]+)s\s+(\S+)/(\S+)(?:\s+->\s+(\S+))?")
recent = deque(maxlen=4000)
with open(path, encoding="utf-8", errors="replace") as fh:
    for line in fh:
        m = pat.search(line)
        if m:
            recent.append((m.group(2), float(m.group(3))))
rows = list(recent)

created = [d for k, d in rows if k == "created"]
all_d = [d for _, d in rows]
bins = [(0, 40), (40, 60), (60, 80), (80, 100), (100, 120), (120, 999)]
print(f"attempts={len(rows)} created={len(created)} mean_dur={st.mean(all_d):.0f}s "
      f"p50={st.median(all_d):.0f}s share_over80={sum(1 for d in all_d if d > 80)/len(all_d)*100:.0f}%")
for lo, hi in bins:
    n = sum(1 for d in created if lo <= d < hi)
    print(f"  created {lo:3d}-{hi if hi < 999 else 999}s: n={n:4d} "
          f"({n/max(1,len(created))*100:4.1f}% of created)")

over = [(k, d) for k, d in rows if d > 80]
print("kinds above 80s:", Counter(k for k, _ in over).most_common())
