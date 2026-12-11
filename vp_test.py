import random
import string

import requests

USER = "narersaahx"
PWD = "dbanamijwt"
HOST = "na-dc.vaultproxies.com"
PORT = 10808
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36")


def line():
    s = "".join(random.choices(string.ascii_lowercase + string.digits, k=8))
    return f"http://{USER}-geo-us-sess-{s}-life-180:{PWD}@{HOST}:{PORT}"


for i in range(4):
    p = line()
    try:
        r = requests.get("https://api.ipify.org", proxies={"http": p, "https": p}, timeout=20)
        ip = r.text.strip()[:20]
        print(f"{i} exit={ip} code={r.status_code}")
    except Exception as e:
        print(f"{i} CONNECT_FAIL {type(e).__name__}")
        continue
    try:
        body = {"username": "probe" + "".join(random.choices(string.digits, k=6)),
                "password": "Aa123456789"}
        r2 = requests.post("https://auth.roblox.com/v2/signup", json=body,
                           headers={"Content-Type": "application/json", "User-Agent": UA},
                           proxies={"http": p, "https": p}, timeout=25)
        t = (r2.text or "").replace("\n", " ")[:160]
        print(f"{i} signup={r2.status_code} body={t}")
    except Exception as e:
        print(f"{i} SIGNUP_FAIL {type(e).__name__}")
