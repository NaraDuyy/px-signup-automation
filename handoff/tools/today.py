import json, time, collections, os
p = r"C:\px-signup\cdp_live.jsonl"
midnight = time.time() - (time.localtime().tm_hour*3600 + time.localtime().tm_min*60 + time.localtime().tm_sec)
c = collections.Counter()
n = 0
with open(p, "rb") as fh:
    fh.seek(0, os.SEEK_END)
    size = fh.tell()
    fh.seek(max(0, size - 6_000_000))
    for line in fh:
        try:
            d = json.loads(line)
        except Exception:
            continue
        if d.get("ts", 0) < midnight:
            continue
        c[d.get("kind", "?")] += 1
        n += 1
print("today_lines=", n)
for k, v in c.most_common():
    print(f"  {k:10s} {v}")
tot = c["created"] + c["refusal"] + c["hold"]
print("rate=", f"{(c['created']/tot*100 if tot else 0):.2f}%", "of", tot)
last = time.time()
print("now=", time.strftime("%H:%M:%S"))
