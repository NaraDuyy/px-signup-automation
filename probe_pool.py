"""Are the sessions in proxy.txt clean? Uses the known discriminator:
clean  -> 403 'Token Validation Failed' (normal CSRF validation)
dirty  -> 403 'Challenge is required to authorize the request'
dead   -> connection error / timeout
"""
import json
import random
import sys

import requests

N = int(sys.argv[1]) if len(sys.argv) > 1 else 10
lines = [l.strip() for l in open("proxy.txt", encoding="utf-8", errors="replace")
         if l.strip()]
random.shuffle(lines)
sample = lines[:N]

HEAD = {"Content-Type": "application/json",
        "User-Agent": ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) "
                       "AppleWebKit/537.36 (KHTML, like Gecko) "
                       "Chrome/158.0.0.0 Safari/537.36")}
BODY = {"username": "probe" + str(random.randint(10**5, 10**6)),
        "password": "Aa123456789"}

clean = dirty = dead = 0
for line in sample:
    p = line if "://" in line else "http://" + line
    try:
        r = requests.post("https://auth.roblox.com/v2/signup", json=BODY,
                          headers=HEAD, proxies={"http": p, "https": p},
                          timeout=25)
        t = r.text.lower()
        if "token validation" in t:
            clean += 1
            tag = "clean"
        elif "challenge" in t:
            dirty += 1
            tag = "DIRTY"
        else:
            tag = "other:%d" % r.status_code
    except Exception as e:
        dead += 1
        tag = "dead:" + type(e).__name__
    print("  %-22s %s" % (line.split("@")[-1][:22], tag))

print("clean=%d dirty=%d dead=%d of %d" % (clean, dirty, dead, len(sample)))
