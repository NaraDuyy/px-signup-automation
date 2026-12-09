"""Same session recipe, two gateways: what does Roblox's signup endpoint answer?

Classifies each exit as:
  validation -> normal CSRF/validation answer (exit accepted)
  px         -> PX / captcha challenge in the answer
  http4xx    -> hard refusal status
  error      -> proxy/transport failure or timeout
"""
import collections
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
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36")
HEAD = {"Content-Type": "application/json", "User-Agent": UA}
N = 30
GW = [("na-dc", "na-dc.vaultproxies.com"), ("eu-dc", "eu-dc.vaultproxies.com")]


def sess():
    return "".join(random.choices(string.ascii_lowercase + string.digits, k=8))


def line_for(gw, s):
    return (f"http://{USER}-geo-us-sess-{s}-life-600:{PWD}@{gw}:{PORT}",
            f"{USER}-geo-us-sess-{s}-life-600")


def one(job):
    tag, gw = job
    s = sess()
    url, user = line_for(gw, s)
    auth = HTTPProxyAuth(user, PWD)
    px = {"http": url, "https": url}
    ip = ""
    try:
        r = requests.get("http://api.ipify.org?format=json", timeout=20, proxies={"http": url}, auth=auth)
        ip = r.json().get("ip", "")
    except Exception:
        pass
    body = {"username": "probe" + "".join(random.choices(string.digits, k=6)),
            "password": "Aa123456789"}
    t0 = time.time()
    try:
        r = requests.post("https://auth.roblox.com/v2/signup", json=body, headers=HEAD,
                          proxies=px, auth=auth, timeout=30)
        txt = r.text.lower()
        if "token validation" in txt or "csrf" in txt:
            kind = "validation"
        elif "captcha" in txt or "challenge" in txt or "px-cdn" in txt:
            kind = "px"
        elif r.status_code >= 400:
            kind = f"http{r.status_code}"
        else:
            kind = "body:" + re.sub(r"\s+", " ", r.text)[:40]
        return tag, kind, ip, time.time() - t0, ""
    except Exception as exc:
        return tag, "error", ip, time.time() - t0, type(exc).__name__


jobs = [(t, g) for t, g in GW for _ in range(N)]
t0 = time.time()
with ThreadPoolExecutor(max_workers=12) as pool:
    rows = list(pool.map(one, jobs))
print(f"ran {len(rows)} probes in {time.time()-t0:.0f}s")
for tag, _ in GW:
    sub = [r for r in rows if r[0] == tag]
    c = collections.Counter(r[1].split(":")[0] for r in sub)
    dt = sorted(r[3] for r in sub)
    ips = {r[2] for r in sub if r[2]}
    print(f"{tag:6s} n={len(sub)} " + " ".join(f"{k}={v}" for k, v in c.most_common())
          + f"  p50={dt[len(dt)//2]:.1f}s distinct_ips={len(ips)}")
    odd = [r for r in sub if not r[1].startswith("validation")]
    for r in odd[:6]:
        print(f"    {r[2] or '-':15s} {r[1][:60]} {r[4]}")
