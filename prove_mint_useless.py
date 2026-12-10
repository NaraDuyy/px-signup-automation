"""Does a successful tiam (solvehub) solve create an account?

Arm A: mint _px3 through the same pinned exit, plant the cookies, submit.
Arm B: no mint, same form of exit, submit.  (control, costs nothing)

Prints cookie NAMES only, exit IPs, status codes and the decoded challenge mode.
No credential, token or cookie value is ever printed.
"""
import base64
import json
import pathlib
import random
import string
import sys
import time

import requests

sys.path.insert(0, r"C:\px-signup")
from px_classify import classify          # noqa: E402
from px_solver import load_env, solve_px  # noqa: E402

load_env()
POOL = pathlib.Path(r"C:\px-signup\proxy.txt")
URL = "https://www.roblox.com/createaccount"
PX_APP = "PXbf8PROpW"
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36")


def pick(idx):
    lines = [l.strip() for l in POOL.read_text(encoding="utf-8").splitlines() if l.strip()]
    return lines[idx % len(lines)]


def sess(proxy, ua=UA):
    s = requests.Session()
    s.trust_env = False
    s.proxies = {"http": proxy, "https": proxy}
    s.headers.update({"User-Agent": ua, "Accept-Language": "en-US,en;q=0.9"})
    return s


def exit_ip(s):
    try:
        return s.get("https://api.ipify.org?format=json", timeout=25).json().get("ip", "?")
    except Exception as e:
        return f"err:{type(e).__name__}"


def cred():
    u = "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(12))
    return "zq" + u, "Aa1!" + u


def submit(s, tag):
    user, pw = cred()
    body = {"username": user, "password": pw, "birthday": "1991-01-01T00:00:00.000Z",
            "gender": 2, "isTosAgreed": True}
    hdr = {"Origin": "https://www.roblox.com", "Referer": URL,
           "Content-Type": "application/json"}
    r = s.post("https://auth.roblox.com/v2/signup", json=body, headers=hdr, timeout=60)
    if r.status_code == 403 and "Token Validation" in r.text:
        hdr["X-CSRF-TOKEN"] = r.headers.get("x-csrf-token", "")
        r = s.post("https://auth.roblox.com/v2/signup", json=body, headers=hdr, timeout=60)
    d = classify(dict(r.headers), r.text[:400], r.status_code)
    print(f"{tag} status={r.status_code} kind={d['kind']} solvable={d['solvable']} "
          f"mode={d['mode'] or '-'} eligible={len(d['eligible'])} "
          f"sitekey={'yes' if d['sitekey'] else 'no'} spend_ok={d['spend_ok']}")
    print(f"{tag} body={r.text[:160]}")
    if r.status_code == 200:
        print(f"{tag} CREATED user={user}")
        with open(r"C:\px-signup\created_route.txt", "a", encoding="utf-8") as f:
            f.write(f"{user}:{pw}\n")
    return r.status_code


# ---------- Arm A: paid mint, same exit ----------
px_a = pick(random.randrange(300))
sA = sess(px_a)
ipA = exit_ip(sA)
print(f"ARM_A exit={ipA} provider=solvehub")
t0 = time.time()
try:
    out = solve_px("solvehub", URL, px_a, "", PX_APP)
    print(f"ARM_A mint OK in {time.time()-t0:.1f}s cookies={sorted(out.get('cookies') or {})} "
          f"cost_usd=0.001")
    ua2 = out.get("user_agent") or UA
    sA.headers["User-Agent"] = ua2
    for k, v in (out.get("cookies") or {}).items():
        sA.cookies.set(k, v, domain=".roblox.com")
    sA.get(URL, timeout=45)
    submit(sA, "ARM_A")
except Exception as e:
    print(f"ARM_A mint FAILED {type(e).__name__}: {str(e)[:160]}")

# ---------- Arm B: control, no mint ----------
px_b = pick(random.randrange(300))
sB = sess(px_b)
print(f"ARM_B exit={exit_ip(sB)} provider=none")
sB.get(URL, timeout=45)
submit(sB, "ARM_B")
