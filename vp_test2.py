import random
import re
import string

import requests

rows = [l.strip() for l in open(r"C:\px-signup\proxy_vault.txt", encoding="utf-8", errors="replace") if l.strip()]
m = re.match(r"http://([^:]+):([^@]+)@([^:]+):(\d+)", rows[0])
old_user, old_pwd, host, port = m.groups()
prefix = old_user.split("-geo-")[0]
life = re.search(r"-life-(\d+)", old_user)
life = life.group(1) if life else "600"
print(f"prefix={prefix} life={life} host={host}:{port} pwdlen={len(old_pwd)}")

UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36")

for i in range(3):
    s = "".join(random.choices(string.ascii_lowercase + string.digits, k=8))
    user = f"{prefix}-geo-us-sess-{s}-life-{life}"
    p = f"http://{user}:{old_pwd}@{host}:{port}"
    try:
        r = requests.get("https://api.ipify.org", proxies={"http": p, "https": p}, timeout=20)
        print(f"{i} exit={r.text.strip()[:20]} code={r.status_code}")
    except Exception as e:
        print(f"{i} CONNECT_FAIL {type(e).__name__}")
        continue
    try:
        body = {"username": "prb" + "".join(random.choices(string.digits, k=7)),
                "password": "Aa123456789"}
        r2 = requests.post("https://auth.roblox.com/v2/signup", json=body,
                           headers={"Content-Type": "application/json", "User-Agent": UA},
                           proxies={"http": p, "https": p}, timeout=25)
        t = (r2.text or "").replace("\n", " ")[:150]
        print(f"{i} signup={r2.status_code} body={t}")
    except Exception as e:
        print(f"{i} SIGNUP_FAIL {type(e).__name__}")
