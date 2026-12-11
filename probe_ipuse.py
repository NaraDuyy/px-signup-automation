import json, collections
p = r"C:\px-signup\cdp_live.jsonl"
per = collections.defaultdict(lambda: collections.Counter())
with open(p, "r", encoding="utf-8", errors="replace") as f:
    for line in f:
        try:
            d = json.loads(line)
        except Exception:
            continue
        ip = d.get("ip") or ""
        k = d.get("kind") or "?"
        if not ip:
            continue
        per[ip][k] += 1
rows = []
for ip, c in per.items():
    a = sum(c.values())
    rows.append((a, c.get("created", 0), ip, c.get("refusal", 0)))
rows.sort(reverse=True)
tot_a = sum(r[0] for r in rows); tot_c = sum(r[1] for r in rows)
print(f"ips={len(rows)} attempts={tot_a} created={tot_c} rate={100.0*tot_c/max(1,tot_a):.2f}%")
print("best exits by creations:")
for a, c, ip, rf in sorted(rows, key=lambda r: -r[1])[:8]:
    print(f"  {ip:16s} attempts={a:5d} created={c:3d} refusal={rf:5d}")
print("busiest exits:")
for a, c, ip, rf in rows[:8]:
    print(f"  {ip:16s} attempts={a:5d} created={c:3d} refusal={rf:5d}")
sub = collections.defaultdict(lambda: collections.Counter())
for ip, c in per.items():
    pre = ".".join(ip.split(".")[:2])
    sub[pre].update(c)
print("by /16:")
for pre, c in sorted(sub.items(), key=lambda kv: -sum(kv[1].values()))[:10]:
    a = sum(c.values()); cr = c.get("created", 0)
    print(f"  {pre}.0.0/16  attempts={a:6d} created={cr:4d} rate={100.0*cr/max(1,a):.2f}%")
