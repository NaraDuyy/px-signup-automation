"""Distribution of wall time for successful attempts, measured from host launch."""
import re
import statistics as st

path = r"C:\px-signup\cdp_live.log"
pat = re.compile(r"w(\d+):\s+(\w+)\s+([\d.]+)s\s+(\S+)/(\S+)(?:\s+->\s+(\S+))?")
rows = []
with open(path, encoding="utf-8", errors="replace") as fh:
    for line in fh:
        m = pat.search(line)
        if m:
            rows.append((m.group(2), float(m.group(3)), m.group(6) or ""))

created = [d for k, d, _ in rows if k == "created"]
others = {}
for k, d, _ in rows:
    others.setdefault(k, []).append(d)


def q(v, p):
    v = sorted(v)
    return v[min(len(v) - 1, int(len(v) * p))]


print(f"parsed={len(rows)} created={len(created)}")
if created:
    print(f"created seconds: min={min(created):.0f} p25={q(created,.25):.0f} "
          f"p50={st.median(created):.0f} p75={q(created,.75):.0f} "
          f"p90={q(created,.90):.0f} max={max(created):.0f}")
for k, v in sorted(others.items(), key=lambda x: -len(x[1])):
    print(f"  {k:12s} n={len(v):4d} p50={st.median(v):5.1f}s max={max(v):5.1f}s")
