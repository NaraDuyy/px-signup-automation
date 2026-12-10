"""Probe a list of host:port:user:pass proxies: does each one exit, from where,
how fast, and what class of network is that address. Credentials are never printed."""
import json
import re
import sys
import time
from concurrent.futures import ThreadPoolExecutor

import requests

PATH = sys.argv[1] if len(sys.argv) > 1 else "_alt_proxies.txt"
raw = [l.strip() for l in open(PATH, errors="ignore") if l.strip() and ":" in l]

lines = []
for l in raw:
    if "://" in l:
        lines.append(l)
        continue
    parts = l.split(":")
    if len(parts) == 4:
        h, p, u, pw = parts
        lines.append(f"http://{u}:{pw}@{h}:{p}")
    elif len(parts) == 2:
        lines.append("http://" + l)

print("lines", len(lines))


def one(u):
    px = {"http": u, "https": u}
    t0 = time.time()
    try:
        r = requests.get("https://api.ipify.org?format=json", proxies=px, timeout=12)
        ip = r.json().get("ip", "")
        return ip, round((time.time() - t0) * 1000), ""
    except Exception as e:
        return "", round((time.time() - t0) * 1000), type(e).__name__


with ThreadPoolExecutor(max_workers=8) as ex:
    res = list(ex.map(one, lines))

ok = [(ip, ms) for ip, ms, err in res if ip]
print("alive", len(ok), "of", len(lines))
for ip, ms in ok:
    print(f"  exit {ip:16s} {ms:5d} ms")

errs = {}
for ip, ms, err in res:
    if err:
        errs[err] = errs.get(err, 0) + 1
print("errors", errs)

ips = sorted({ip for ip, _ in ok})
if ips:
    try:
        r = requests.post("http://ip-api.com/batch?fields=query,as,isp,org,country",
                          json=ips, timeout=20)
        for d in r.json():
            print(f"  {d.get('query'):16s} {d.get('country','?'):3s} "
                  f"{d.get('as','?')[:46]:46s} {d.get('isp','?')[:34]}")
    except Exception as e:
        print("asn_lookup_failed", type(e).__name__)
