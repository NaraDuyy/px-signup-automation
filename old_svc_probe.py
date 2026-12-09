"""Sample exits on an older service's credentials vs the current one.

With VaultProxies the username picks the pool and the gateway is just an entry
point, so if 11213's pool is the refused one, the old credentials should show a
different set of addresses.
"""
import pathlib
import random
import string
from concurrent.futures import ThreadPoolExecutor

import requests
from requests.auth import HTTPProxyAuth

BASE = "https://vaultproxies.net"
key = ""
for line in pathlib.Path("vaultproxies_key.txt").read_text(encoding="utf-8").splitlines():
    if line.strip().startswith("KEY="):
        key = line.split("=", 1)[1].strip()
        break

svcs = requests.get(BASE + "/api/customer/services",
                    headers={"X-API-Key": key}, timeout=40).json()["services"]
by_id = {s["id"]: s for s in svcs}
PORT = 10808
GW = "na-dc.vaultproxies.com"


def sample(svc, n=6):
    user0 = svc["username"]
    pwd = svc["password"]

    def one(_):
        s = "".join(random.choices(string.ascii_lowercase + string.digits, k=8))
        user = f"{user0}-geo-us-sess-{s}-life-600"
        url = f"http://{GW}:{PORT}"
        try:
            r = requests.get("http://api.ipify.org?format=json", timeout=20,
                             proxies={"http": url}, auth=HTTPProxyAuth(user, pwd))
            return r.json().get("ip", "")
        except Exception as exc:
            return type(exc).__name__

    with ThreadPoolExecutor(max_workers=n) as pool:
        return list(pool.map(one, range(n)))


def org(ip):
    if not ip or not ip[0].isdigit():
        return ip
    try:
        j = requests.get(f"https://ipinfo.io/{ip}/json", timeout=12).json()
        return f"{ip:16s} {j.get('country',''):3s} {j.get('org','')[:40]}"
    except Exception:
        return ip


for sid in (11213, 10730, 10703):
    svc = by_id.get(sid)
    if not svc:
        print(sid, "missing")
        continue
    ips = sample(svc)
    print(f"== svc {sid} status={svc.get('status')} got={sum(1 for i in ips if i and i[0].isdigit())}/6")
    for row in dict.fromkeys(org(ip) for ip in ips):
        print("   ", row)
