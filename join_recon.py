"""Recon: how many accounts in the test set are actually usable?

Checks the file shape (user:pass:cookie) and verifies a sample live through
their own proxy exit, so we know whether the set is real before building the
join path on top of it.
"""
import pathlib
import random
import sys

import requests

TEST = pathlib.Path(r"C:\Users\ADMIN\Desktop\Eldorado Uploader\eldorado"
                    r"\captcha_v2_accounts_2026_11_28.txt")
PROXY = pathlib.Path(r"C:\Users\ADMIN\Desktop\roblox-account-checker\proxy.txt")

lines = [l.strip() for l in TEST.read_text(encoding="utf-8", errors="replace").splitlines() if l.strip()]
print("lines:", len(lines))
parsed, bad = [], []
for ln in lines:
    parts = ln.split(":", 2)
    if len(parts) == 3 and parts[2].startswith("_|WARNING"):
        parsed.append({"user": parts[0], "pw": parts[1], "cookie": parts[2]})
    else:
        bad.append(ln[:60])
print("parsed user:pass:cookie ->", len(parsed), "| unrecognised ->", len(bad))
if bad:
    print("  sample bad:", bad[:2])

proxies = [p.strip() for p in PROXY.read_text(encoding="utf-8", errors="replace").splitlines()
           if p.strip() and not p.startswith("#")]
print("proxy pool:", len(proxies))

sample = random.sample(parsed, min(3, len(parsed)))
for acct in sample:
    line = proxies[random.randrange(len(proxies))]
    # lines are host:port:user:pass (colon-separated, no scheme, no @)
    parts = line.split(":")
    if len(parts) >= 4:
        host, port, user, pw = parts[0], parts[1], parts[2], ":".join(parts[3:])
    elif len(parts) == 2:
        host, port, user, pw = parts[0], parts[1], "", ""
    else:
        continue
    from urllib.parse import quote
    px = "http://%s:%s@%s:%s" % (quote(user, safe=""), quote(pw, safe=""), host, port)
    try:
        r = requests.get("https://users.roblox.com/v1/users/authenticated",
                         cookies={".ROBLOSECURITY": acct["cookie"]},
                         proxies={"http": px, "https": px}, timeout=40)
        j = r.json() if r.content else {}
        print("%-18s http=%s name=%s id=%s" %
              (acct["user"], r.status_code, j.get("name"), j.get("id")))
    except Exception as e:
        print("%-18s ERR %s" % (acct["user"], type(e).__name__))
