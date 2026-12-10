"""Does a 403 'captchav2' hide a successfully created account?

For each attempt: submit the signup POST, record the exact refusal, then ask the
public API whether that username now exists. A created account that answered 403
would show up in users/v1/usernames/users with an id, and would make
auth/v1/usernames/validate stop saying 'valid' (i.e. available).

No mint: this is about whether the refusal is truthful, not about PX.
Prints usernames and statuses only; no credentials beyond the throwaway ones.
"""
import json
import pathlib
import random
import string
import sys
import time

import requests

URL = "https://www.roblox.com/createaccount"
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36")
lines = [l.strip() for l in pathlib.Path(r"C:\px-signup\proxy.txt").read_text(
    encoding="utf-8").splitlines() if l.strip()]


def sess(proxy):
    s = requests.Session()
    s.trust_env = False
    s.proxies = {"http": proxy, "https": proxy}
    s.headers.update({"User-Agent": UA, "Accept-Language": "en-US,en;q=0.9"})
    return s


def exists(s, name):
    """(exists, id_or_none) straight from the public users API."""
    try:
        r = s.post("https://users.roblox.com/v1/usernames/users",
                   json={"usernames": [name], "excludeBannedUsers": False}, timeout=30)
        data = (r.json() or {}).get("data") or []
        if data:
            return True, data[0].get("id")
        return False, None
    except Exception as e:
        return None, type(e).__name__


def validate(s, name):
    try:
        r = s.get("https://auth.roblox.com/v1/usernames/validate",
                  params={"username": name, "birthday": "1991-01-01T00:00:00.000Z",
                          "context": "Signup"}, timeout=30)
        j = r.json() or {}
        return j.get("code"), (j.get("message") or "")[:40]
    except Exception as e:
        return None, type(e).__name__


rows = []
for i in range(3):
    proxy = random.choice(lines)
    s = sess(proxy)
    u = "zq" + "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(12))
    pw = "Aa1!" + u
    s.get(URL, timeout=45)
    body = {"username": u, "password": pw, "birthday": "1991-01-01T00:00:00.000Z",
            "gender": 2, "isTosAgreed": True}
    hdr = {"Origin": "https://www.roblox.com", "Referer": URL,
           "Content-Type": "application/json"}
    r = s.post("https://auth.roblox.com/v2/signup", json=body, headers=hdr, timeout=60)
    if r.status_code == 403 and "Token Validation" in r.text:
        hdr["X-CSRF-TOKEN"] = r.headers.get("x-csrf-token", "")
        r = s.post("https://auth.roblox.com/v2/signup", json=body, headers=hdr, timeout=60)
    ctype = r.headers.get("rblx-challenge-type", "")
    cid = r.headers.get("rblx-challenge-id", "")[:45]
    code0, msg0 = validate(s, u)
    ex2, id2 = exists(s, u)
    time.sleep(10)
    ex12, id12 = exists(s, u)
    code12, msg12 = validate(s, u)
    rows.append(dict(user=u, status=r.status_code, ctype=ctype, cid=cid,
                     body=r.text[:90], val_before=(code0, msg0),
                     exists_2s=ex2, id_2s=id2, exists_12s=ex12, id_12s=id12,
                     val_after=(code12, msg12)))
    print(json.dumps(rows[-1], ensure_ascii=False))

pathlib.Path(r"C:\px-signup\truth_check.jsonl").write_text(
    "\n".join(json.dumps(x, ensure_ascii=False) for x in rows), encoding="utf-8")
print("created_any =", any(x["exists_12s"] is True for x in rows))
