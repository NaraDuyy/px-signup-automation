"""Is the pool giving us fresh IPs, or recycling the same burned ones?

Takes two samples of live sessions a short time apart and compares them.
High overlap between rounds means the gateway is serving from a small set
(no replenishment); low overlap means fresh exits keep arriving and the problem
is per-IP reputation rather than pool exhaustion.
"""
import collections
import concurrent.futures
import random
import re
import string
import sys
import time
import urllib.request

N = int(sys.argv[1]) if len(sys.argv) > 1 else 150
GAP = int(sys.argv[2]) if len(sys.argv) > 2 else 120

src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)


def probe(_):
    sess = "".join(random.choices(string.ascii_lowercase + string.digits, k=10))
    line = f"http://{user}-geo-us-sess-{sess}-life-600:{pwd}@{host}:{port}"
    try:
        op = urllib.request.build_opener(
            urllib.request.ProxyHandler({"http": line, "https": line}))
        with op.open("https://api.ipify.org", timeout=20) as r:
            return r.read().decode().strip()
    except Exception:
        return None


def round_of(n):
    with concurrent.futures.ThreadPoolExecutor(max_workers=15) as ex:
        return [ip for ip in ex.map(probe, range(n)) if ip]


a = round_of(N)
print(f"round1: {len(a)} answered, {len(set(a))} distinct")
time.sleep(GAP)
b = round_of(N)
print(f"round2: {len(b)} answered, {len(set(b))} distinct")

sa, sb = set(a), set(b)
ov = sa & sb
tot = len(sa | sb)
print(f"cumulative distinct = {tot}")
print(f"overlap = {len(ov)} ({100*len(ov)/max(1,min(len(sa),len(sb))):.0f}% of round1)")
su24 = lambda s: {".".join(i.split(".")[:3]) for i in s}
print(f"distinct /24 round1={len(su24(sa))} round2={len(su24(sb))} "
      f"combined={len(su24(sa | sb))}")
rep = collections.Counter(a + b).most_common(5)
print("most repeated IPs:", rep)
