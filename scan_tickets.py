"""Scan an account file for ticket-capable sessions (no client, no risk).

For each account: /v1/users/authenticated -> csrf -> /v1/authentication-ticket.
Writes the capable ones to ticket_ok_<stem>.txt and prints a summary.
"""
import pathlib
import sys
import time

import requests

HERE = pathlib.Path(r"C:/Users/ADMIN/Desktop/roblox-account-checker")
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36")


def probe(ck):
    s = requests.Session(); s.trust_env = False
    try:
        a = s.get("https://users.roblox.com/v1/users/authenticated",
                  headers={"Cookie": ".ROBLOSECURITY=" + ck, "User-Agent": UA},
                  timeout=20, proxies={"http": None, "https": None})
        if a.status_code != 200:
            return f"auth_{a.status_code}", False
        lo = s.post("https://auth.roblox.com/v2/logout",
                    headers={"Cookie": ".ROBLOSECURITY=" + ck, "User-Agent": UA},
                    timeout=20, proxies={"http": None, "https": None})
        csrf = lo.headers.get("x-csrf-token")
        if not csrf:
            return f"csrf_{lo.status_code}", False
        t = s.post("https://auth.roblox.com/v1/authentication-ticket",
                   headers={"rbxauthenticationnegotiation": "1",
                            "referer": "https://www.roblox.com/camel",
                            "Content-Type": "application/json",
                            "x-csrf-token": csrf, "User-Agent": UA},
                   cookies={".ROBLOSECURITY": ck}, timeout=20,
                   proxies={"http": None, "https": None})
        if t.headers.get("rbx-authentication-ticket"):
            return "ticket_ok", True
        return f"ticket_{t.status_code}", False
    except Exception as e:
        return f"err_{type(e).__name__}", False


def main():
    src = pathlib.Path(sys.argv[1])
    rows = [l.strip() for l in src.read_text(encoding="utf-8").splitlines() if l.strip()]
    out = HERE / f"ticket_ok_{src.stem}.txt"
    stats = {}
    ok = []
    t0 = time.time()
    for i, line in enumerate(rows, 1):
        user, pwd, ck = line.split(":", 2)
        res, good = probe(ck)
        stats[res] = stats.get(res, 0) + 1
        if good:
            ok.append(line)
        if i % 20 == 0:
            print(f"  {i}/{len(rows)} ... {stats}", flush=True)
    if ok:
        out.write_text("\n".join(ok) + "\n", encoding="utf-8")
    print(f"\nscanned {len(rows)} in {int(time.time()-t0)}s")
    print("results:", stats)
    print(f"ticket-capable: {len(ok)}" + (f" -> {out.name}" if ok else ""))


if __name__ == "__main__":
    main()
