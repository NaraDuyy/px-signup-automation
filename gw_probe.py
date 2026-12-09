"""Ask both VaultProxies gateways for an exit IP on the same account, one line each."""
import random
import re
import string
import time
from concurrent.futures import ThreadPoolExecutor

import requests
from requests.auth import HTTPProxyAuth

src = open(r"C:\px-signup\vp_refill.py", encoding="utf-8").read()
USER = re.search(r'USER\s*=\s*"([^"]+)"', src).group(1)
PWD = re.search(r'PWD\s*=\s*"([^"]+)"', src).group(1)
PORT = int(re.search(r'PORT\s*=\s*int\("(\d+)"\)', src).group(1))

GATEWAYS = ("na-dc.vaultproxies.com", "eu-dc.vaultproxies.com")


def one(gw):
    s = "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(8))
    url = f"http://{gw}:{PORT}"
    user = f"{USER}-geo-us-sess-{s}-life-600"
    t0 = time.time()
    try:
        r = requests.get("http://api.ipify.org?format=json", timeout=25,
                         proxies={"http": url},
                         auth=HTTPProxyAuth(user, PWD))
        return gw, r.status_code, r.text[:60], time.time() - t0
    except Exception as exc:
        return gw, 0, f"{type(exc).__name__}: {str(exc)[:60]}", time.time() - t0


jobs = [gw for gw in GATEWAYS for _ in range(3)]
with ThreadPoolExecutor(max_workers=6) as pool:
    for gw, code, body, dt in pool.map(one, jobs):
        print(f"  {gw:26s} {code} {dt:5.1f}s  {body}")
