"""One real signup POST through the DC relay; print status + block signature (no secrets)."""
import json
import random
import string
import time

import requests

PROXY = "http://127.0.0.1:18080"
s = requests.Session()
s.trust_env = False
s.proxies = {"http": PROXY, "https": PROXY}
s.headers.update({
    "User-Agent": "Roblox/WinInet",
    "Content-Type": "application/json;charset=UTF-8",
    "Accept": "application/json",
    "Origin": "https://www.roblox.com",
    "Referer": "https://www.roblox.com/",
})

u = "".join(random.choice(string.ascii_lowercase) for _ in range(3)) + str(random.randint(10000000, 99999999))

# warm-up like the client does
for path in ("https://auth.roblox.com/v1/usernames/validate?context=Signup&username=%s&birthday=1991-01-01" % u,):
    r = s.get(path, timeout=25)
    print("validate %s %s" % (r.status_code, r.text[:80]))

body = {
    "username": u,
    "password": "Aa1!" + "".join(random.choice(string.ascii_letters + string.digits) for _ in range(10)),
    "birthday": "1991-01-01",
    "gender": 2,
    "isTosAgreementBoxChecked": True,
    "agreementIds": [],
}
t0 = time.time()
r = s.post("https://auth.roblox.com/v2/signup", json=body, timeout=30)
print("POST /v2/signup -> %s in %.1fs" % (r.status_code, time.time() - t0))
txt = r.text[:600].replace("\n", " ")
print("body:", txt)
low = r.text.lower()
for sig in ("challenge", "px-captcha", "perimeterx", "appid", "blocked", "captcha"):
    if sig in low:
        print("signature:", sig)
