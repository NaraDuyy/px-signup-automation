"""Sample exit IPs through both gateways, then look up each one's ASN/org/country."""
import random
import re
import string
from concurrent.futures import ThreadPoolExecutor

import requests
from requests.auth import HTTPProxyAuth

src = open(r"C:\px-signup\vp_refill.py", encoding="utf-8").read()
USER = re.search(r'USER\s*=\s*"([^"]+)"', src).group(1)
PWD = re.search(r'PWD\s*=\s*"([^"]+)"', src).group(1)
PORT = int(re.search(r'PORT\s*=\s*int\("(\d+)"\)', src).group(1))

GW = {"na-dc": "na-dc.vaultproxies.com", "eu-dc": "eu-dc.vaultproxies.com"}


def exit_ip(item):
    tag, gw = item
    s = "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(8))
    user = f"{USER}-geo-us-sess-{s}-life-600"
    try:
        r = requests.get("http://api.ipify.org?format=json", timeout=25,
                         proxies={"http": f"http://{gw}:{PORT}"},
                         auth=HTTPProxyAuth(user, PWD))
        return tag, r.json().get("ip", "")
    except Exception:
        return tag, ""


def info(ip):
    if not ip:
        return ip, {"country": "", "org": "", "asn": ""}
    try:
        j = requests.get(f"https://ipinfo.io/{ip}/json", timeout=15).json()
        return ip, {"country": j.get("country", ""), "org": j.get("org", "")[:44]}
    except Exception:
        return ip, {}


jobs = [(t, g) for t, g in GW.items() for _ in range(5)]
with ThreadPoolExecutor(max_workers=10) as pool:
    got = list(pool.map(exit_ip, jobs))
ips = [ip for _, ip in got if ip]
with ThreadPoolExecutor(max_workers=10) as pool:
    rows = list(pool.map(info, ips))

tag_of = {}
for t, g in jobs:
    pass
for t, ip in got:
    tag_of.setdefault(ip, t)
for ip, j in rows:
    print(f"  {tag_of.get(ip,'?'):6s} {ip:16s} {j.get('country',''):3s} {j.get('org','')}")

orgs = sorted({j.get("org", "") for _, j in rows if j.get("org")})
print("distinct orgs:", len(orgs))
for o in orgs[:8]:
    print("   ", o)
