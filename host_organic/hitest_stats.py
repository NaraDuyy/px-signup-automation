"""hitest_stats.py — feature report on logs/hitest_ev.json (bot-vs-human metrics)."""
import json
import math
import statistics as st

ev = json.load(open(r"C:\Users\ADMIN\rbxwv2\logs\hitest_ev.json", encoding="utf-8"))
keys = [e for e in ev if e["ev"] in ("kd", "ku")]

# ---- pair kd/ku per code in order
kd_open = {}
dwells = []
flights = []
roll = 0
pairs = 0
seq = []  # (code, kd_t, ku_t)
cur = {}

for e in keys:
    c = e["code"]
    if e["ev"] == "kd":
        kd_open[c] = e["t"]
    else:
        if c in kd_open:
            t0 = kd_open.pop(c)
            seq.append((c, t0, e["t"]))
            dwells.append(e["t"] - t0)

# order by kd time
seq.sort(key=lambda s: s[1])
for a, b in zip(seq, seq[1:]):
    if a[0].startswith("Shift") or b[0].startswith("Shift"):
        continue
    pairs += 1
    fl = b[1] - a[2]
    flights.append(fl)
    if b[1] < a[2]:
        roll += 1

# shift lead: shift kd -> next non-shift kd
leads = []
for i, e in enumerate(keys):
    if e["ev"] == "kd" and e["code"].startswith("Shift"):
        for e2 in keys[i + 1:]:
            if e2["ev"] == "kd" and not e2["code"].startswith("Shift"):
                leads.append(e2["t"] - e["t"]); break

ins = [e for e in ev if e["ev"] == "in"]
its = {}
for e in ins:
    its[e.get("it", "?")] = its.get(e.get("it", "?"), 0) + 1
trusted_false = sum(1 for e in keys if not e.get("tr", False))
bs = sum(1 for e in keys if e["ev"] == "kd" and e["code"] == "Backspace") // 2

def hist(vals, bins):
    out = []
    for lo, hi in bins:
        out.append(sum(1 for v in vals if lo <= v < hi))
    return out


def shannon(vals, bins):
    h = hist(vals, bins)
    n = sum(h) or 1
    return -sum((c / n) * math.log2(c / n) for c in h if c)

print(f"key events        : {len(keys)}  (input events {len(ins)})")
print(f"dwell ms          : median {st.median(dwells):.0f}  min {min(dwells):.0f}  max {max(dwells):.0f}  "
      f"mean {st.mean(dwells):.0f}  sd {st.pstdev(dwells):.0f}  n={len(dwells)}")
print(f"flight ms         : median {st.median(flights):.0f}  min {min(flights):.0f}  max {max(flights):.0f}  "
      f"sd {st.pstdev(flights):.0f}  n={len(flights)}")
print(f"rollover          : {roll}/{pairs} = {roll / max(pairs, 1) * 100:.0f}%")
print(f"shift lead ms     : {[int(x) for x in leads]}")
print(f"backspaces        : {bs}")
print(f"inputType         : {its}")
print(f"untrusted events  : {trusted_false}")
gaps = sorted(b[1] - a[2] for a, b in zip(seq, seq[1:]))
pauses = [g for g in gaps if g > 300]
print(f"pauses >300ms     : {len(pauses)} -> {[int(g) for g in pauses]}")
print(f"dwell hist (<50,50-150,150-250,250+) : {hist(dwells, [(0,50),(50,150),(150,250),(250,9999)])}")
print(f"flight hist (<40,40-120,120-250,250+) : {hist(flights, [(0,40),(40,120),(120,250),(250,9999)])}")
bins = [(0,50),(50,100),(100,150),(150,200),(200,300),(300,600),(600,9999)]
print(f"flight entropy    : {shannon(flights, bins):.2f} bits")
print(f"dwell entropy     : {shannon(dwells, bins):.2f} bits")
