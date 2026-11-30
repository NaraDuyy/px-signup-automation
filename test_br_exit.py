"""Can the datacenter plan exit from Brazil? Try the geo token and report."""
import random
import re
import string

import requests

src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)
print(f"gateway={host}:{port}")

for geo in ("br", "us"):
    sess = "".join(random.choices(string.ascii_lowercase + string.digits, k=8))
    u = f"{user}-geo-{geo}-sess-{sess}-life-300"
    p = f"http://{u}:{pwd}@{host}:{port}"
    try:
        r = requests.get("https://ipinfo.io/json", proxies={"http": p, "https": p},
                         timeout=30)
        j = r.json() if r.ok else {}
        print(f"  geo={geo}: {r.status_code} ip={j.get('ip')} country={j.get('country')} city={j.get('city')}")
    except Exception as e:
        print(f"  geo={geo}: {type(e).__name__}: {str(e)[:100]}")
