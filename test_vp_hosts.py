"""Which gateway actually serves the new service? Try each host with the new login."""
import random
import re
import socket
import string

import requests

src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)
port = int(re.search(r'^PORT = (\d+)', src, re.M).group(1))

for host in ("eu-dc.vaultproxies.com", "na-dc.vaultproxies.com",
             "dc.vaultproxies.com", "eu.vaultproxies.com"):
    try:
        ip = socket.gethostbyname(host)
    except Exception as e:
        print(f"{host:32} dns=FAIL {type(e).__name__}")
        continue
    try:
        s = socket.create_connection((host, port), timeout=8)
        s.close()
        tcp = "open"
    except Exception as e:
        tcp = f"closed({type(e).__name__})"
    print(f"{host:32} ip={ip:15} tcp={tcp}")
    if tcp != "open":
        continue
    sess = "".join(random.choices(string.ascii_lowercase + string.digits, k=8))
    u = f"{user}-geo-us-sess-{sess}-life-180"
    p = f"http://{u}:{pwd}@{host}:{port}"
    try:
        r = requests.get("http://api.ipify.org", proxies={"http": p, "https": p},
                         timeout=25)
        print(f"    -> {r.status_code} ip={r.text.strip()[:20]}")
    except Exception as e:
        print(f"    -> {type(e).__name__}: {str(e)[:120]}")
