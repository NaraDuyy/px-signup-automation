"""Print proxy pool composition with credentials masked."""
import collections
import os
import re
import sys

base = os.path.dirname(os.path.abspath(__file__))
path = os.path.join(base, "proxy.txt")
rows = [l.strip() for l in open(path, encoding="utf-8", errors="replace") if l.strip()]
hosts = collections.Counter()
ports = collections.Counter()
noport = 0
for r in rows:
    m = re.search(r"@([^:/@]+)(?::(\d+))?", r)
    if m:
        hosts[m.group(1)] += 1
        if m.group(2):
            ports[m.group(2)] += 1
    else:
        m2 = re.match(r"(?:https?|socks5)://([^:/]+)", r)
        if m2:
            hosts[m2.group(1)] += 1
        else:
            noport += 1
print(f"file={path}")
print(f"lines={len(rows)} bare={noport}")
for h, n in hosts.most_common(8):
    print(f"  host {h}  x{n}")
pl = sorted(int(p) for p in ports)
if pl:
    print(f"ports={len(pl)} range={pl[0]}-{pl[-1]}")
# first line shape, credentials replaced
if rows:
    s = rows[0]
    s = re.sub(r"//[^@/]+@", "//[REDACTED]@", s)
    s = re.sub(r"^([^:@/]+):([^@/]+)@", "[REDACTED]@", s)
    print(f"shape={s}")
