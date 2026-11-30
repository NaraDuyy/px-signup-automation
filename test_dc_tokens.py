"""Which username grammar actually changes the exit country on dc_unlim?

Tries the plausible country tokens against both gateways the plan exposes
(na-dc and eu-dc) and reports the real exit from ipinfo.
"""
import pathlib
import random
import re
import string

import requests

key = ""
for line in pathlib.Path("vaultproxies_key.txt").read_text(encoding="utf-8").splitlines():
    if line.strip().startswith("KEY="):
        key = line.split("=", 1)[1].strip()
        break

# gateway credentials straight from the generate endpoint (no secrets printed)
H = {"X-API-Key": key, "Content-Type": "application/json"}
r = requests.post("https://vaultproxies.net/api/customer/proxies/generate", headers=H,
                  json={"service_id": 10730, "plan_key": "dc_unlim", "country": "us",
                        "protocol": "HTTP", "format": "ip:port:user:pass"}, timeout=60)
line = r.json()["generation"]["output_line"]
_, port, user, pwd = line.split(":")

tokens = ["geo-br", "country-br", "cc-br", "loc-br", None]
hosts = ["na-dc.vaultproxies.com", "eu-dc.vaultproxies.com"]

for host in hosts:
    for tok in tokens:
        sess = "".join(random.choices(string.ascii_lowercase + string.digits, k=6))
        u = user if tok is None else f"{user}-{tok}-sess-{sess}-life-300"
        proxy = f"http://{u}:{pwd}@{host}:{port}"
        try:
            p = requests.get("https://ipinfo.io/json",
                             proxies={"http": proxy, "https": proxy}, timeout=25)
            j = p.json() if p.ok else {}
            print(f"{host[:6]:6s} tok={str(tok):11s} -> {p.status_code} "
                  f"{j.get('country')} {str(j.get('city'))[:16]:16s} {str(j.get('org'))[:28]}")
        except Exception as e:
            print(f"{host[:6]:6s} tok={str(tok):11s} -> {type(e).__name__}: {str(e)[:44]}")
