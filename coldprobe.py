"""ColdProxies day-one probe: is it US, and how many distinct /24s?

Usage:  python coldprobe.py [sessions] [workers]
        python coldprobe.py 100 15

Reads coldproxies.env. Each sample leases its own sticky session
(country-us, 5m) so every row is an independent exit.
"""
import collections
import concurrent.futures
import json
import os
import random
import string
import sys
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
N = int(sys.argv[1]) if len(sys.argv) > 1 else 100
W = int(sys.argv[2]) if len(sys.argv) > 2 else 15

cfg = {}
for ln in open(os.path.join(HERE, "coldproxies.env"), encoding="utf-8"):
    ln = ln.strip()
    if "=" in ln and not ln.startswith("#"):
        k, v = ln.split("=", 1)
        cfg[k.strip()] = v.strip()

GW = cfg.get("GATEWAY") or f"gw-{cfg['SERVICE_ID']}.coldproxy.com"
USER, PWD, PORT = cfg["PROXY_USERNAME"], cfg["PROXY_PASSWORD"], cfg.get("PORT", "30000")


def proxy_for(sid):
    u = f"{USER}-country-us-session-{sid}-time-5m"
    return f"http://{u}:{PWD}@{GW}:{PORT}"


def fetch(url, proxy, timeout=25):
    op = urllib.request.build_opener(urllib.request.ProxyHandler({"http": proxy, "https": proxy}))
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    with op.open(req, timeout=timeout) as r:
        return r.read().decode("utf-8", "replace")


def one(_):
    sid = "".join(random.choices(string.digits, k=8)).lstrip("0") or "1"
    p = proxy_for(sid)
    try:
        d = json.loads(fetch("https://api.ipify.org?format=json", p))
        return d.get("ip")
    except Exception as e:
        return None


with concurrent.futures.ThreadPoolExecutor(max_workers=W) as ex:
    ips = [ip for ip in ex.map(one, range(N)) if ip]

print(f"sessions={N} answered={len(ips)} distinct_ips={len(set(ips))}")
subnets = collections.Counter(".".join(i.split(".")[:3]) for i in ips)
print(f"distinct /24 = {len(subnets)}")
print("top /24:", subnets.most_common(5))

# geo check on a few, through their own sessions
sample = ips[:8]
countries = collections.Counter()
for i in sample:
    try:
        # reuse a fresh session; geo result is per-exit, so just report the IP's country
        sid = "".join(random.choices(string.digits, k=8)).lstrip("0") or "1"
        j = json.loads(fetch(f"https://ipinfo.io/{i}/json", proxy_for(sid)))
        countries[j.get("country", "?")] += 1
    except Exception:
        countries["lookup_failed"] += 1
print("countries (ipinfo):", dict(countries))

if ips:
    print("sample:", ips[:5])
