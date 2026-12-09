"""Are the datacenter lines still serving? Sample 6 of them to a real page."""
import os
import re
import time
from concurrent.futures import ThreadPoolExecutor

import requests

base = os.path.dirname(os.path.abspath(__file__))
rows = [l.strip() for l in open(os.path.join(base, "proxy.txt"), encoding="utf-8", errors="replace") if l.strip()]
vp = [r for r in rows if "vaultproxies" in r]
print(f"pool: total={len(rows)} vaultproxies={len(vp)}")

sample = vp[:: max(1, len(vp) // 6)][:6]
URL = "https://www.roblox.com/createaccount"


def hit(line):
    t0 = time.time()
    try:
        r = requests.get(URL, proxies={"http": line, "https": line}, timeout=25,
                         headers={"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/154.0.0.0"})
        return r.status_code, time.time() - t0, len(r.text or "")
    except Exception as e:
        return type(e).__name__, time.time() - t0, 0


with ThreadPoolExecutor(max_workers=6) as ex:
    for (st, dt, n) in ex.map(hit, sample):
        print(f"  {st} {dt:5.1f}s {n:>6}B")
