"""Latency/error at increasing concurrency through the current pool."""
import concurrent.futures as cf
import os
import random
import statistics
import sys
import time

import requests

base = os.path.dirname(os.path.abspath(__file__))
lines = [l.strip() for l in open(os.path.join(base, "proxy.txt"), encoding="utf-8", errors="replace") if l.strip()]
URL = "https://www.roblox.com/createaccount"
UA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36"


def hit(line):
    t0 = time.time()
    try:
        r = requests.get(URL, proxies={"http": line, "https": line}, timeout=40,
                         headers={"User-Agent": UA})
        return r.status_code, time.time() - t0, len(r.text or 0)
    except Exception as e:
        return type(e).__name__, time.time() - t0, 0


for n in (int(sys.argv[1]) if len(sys.argv) > 1 else 24,):
    sample = random.sample(lines, min(n, len(lines)))
    t0 = time.time()
    with cf.ThreadPoolExecutor(max_workers=n) as ex:
        res = list(ex.map(hit, sample))
    wall = time.time() - t0
    ok = [d for s, d, sz in res if s == 200 and sz > 20000]
    bad = [(s, round(d, 1)) for s, d, sz in res if not (s == 200 and sz > 20000)]
    lat = sorted(d for _, d, _ in res)
    print(f"n={n} wall={wall:.1f}s ok={len(ok)}/{n} "
          f"p50={statistics.median(lat):.1f}s p95={lat[int(len(lat)*0.95)-1]:.1f}s max={lat[-1]:.1f}s")
    if bad:
        print("  failures:", bad[:8])
