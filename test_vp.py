"""Test one VaultProxies session with the credentials now in vp_refill.py."""
import random
import re
import string

import requests

src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = int(re.search(r'^PORT = (\d+)', src, re.M).group(1))
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)
print(f"gateway={host}:{port} user_prefix={user[:4]}*** pwd_len={len(pwd)}")

for attempt in range(3):
    sess = "".join(random.choices(string.ascii_lowercase + string.digits, k=8))
    u = f"{user}-geo-us-sess-{sess}-life-180"
    p = f"http://{u}:{pwd}@{host}:{port}"
    try:
        r = requests.get("https://api.ipify.org", proxies={"http": p, "https": p},
                         timeout=25)
        print(f"  attempt {attempt+1}: {r.status_code} ip={r.text.strip()[:20]}")
        if r.ok:
            break
    except Exception as e:
        print(f"  attempt {attempt+1}: {type(e).__name__}: {str(e)[:90]}")
