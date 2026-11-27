import re

lines = open("import.log", encoding="utf-8", errors="replace").read().splitlines()
chunks = []
for ln in lines:
    m = re.search(r"chunk \d+: imported=(\d+)", ln)
    if m:
        chunks.append(int(m.group(1)))
rl = sum(1 for ln in lines if "rate_limited" in ln)
runs = sum(1 for ln in lines if "done: {'imported'" in ln)
print("total chunk-import requests:", len(chunks))
print("total accounts imported:", sum(chunks))
print("runs with imports:", runs)
print("rate_limited lines:", rl)
print("last 6 chunk imports:", chunks[-6:])
print("sum of last 3 runs (= last ~60 min at 20-min cadence):", sum(chunks[-3:]))
print("sum of last 6 runs (= last ~2 h):", sum(chunks[-6:]))
