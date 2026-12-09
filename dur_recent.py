"""Created-attempt wall time (host launch -> account saved), recent window only."""
import re
import statistics as st
from collections import deque

path = r"C:\px-signup\cdp_live.log"
pat = re.compile(r"w(\d+):\s+(\w+)\s+([\d.]+)s\s+(\S+)/(\S+)(?:\s+->\s+(\S+))?")
recent = deque(maxlen=3000)
with open(path, encoding="utf-8", errors="replace") as fh:
    for line in fh:
        m = pat.search(line)
        if m:
            recent.append((m.group(2), float(m.group(3))))

rows = list(recent)
created = [d for k, d in rows if k == "created"]
print(f"recent_attempts={len(rows)} created={len(created)}")


def q(v, p):
    v = sorted(v)
    return v[min(len(v) - 1, int(len(v) * p))]


if created:
    print(f"created: min={min(created):.0f}s p10={q(created,.10):.0f}s "
          f"p25={q(created,.25):.0f}s p50={st.median(created):.0f}s "
          f"p75={q(created,.75):.0f}s p90={q(created,.90):.0f}s max={max(created):.0f}s")
    acc = len(created) / len(rows) * 100 if rows else 0
    print(f"acceptance_recent={acc:.1f}%")
