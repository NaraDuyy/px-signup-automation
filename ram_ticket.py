"""RAM-style authentication ticket: CSRF and ticket both from the ticket
endpoint (trailing slash), with a game-page Referer.

Usage: python ram_ticket.py <accounts_file> [count] [start]
"""
import pathlib
import sys

import requests

HERE = pathlib.Path(r"C:/Users/ADMIN/Desktop/roblox-account-checker")
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36")
REFERER = "https://www.roblox.com/games/4924922222/Brookhaven-RP"
URL = "https://auth.roblox.com/v1/authentication-ticket/"


def ram_ticket(ck):
    s = requests.Session(); s.trust_env = False
    hdr = {"Cookie": ".ROBLOSECURITY=" + ck, "User-Agent": UA, "Referer": REFERER}
    try:
        r1 = s.post(URL, headers=hdr, timeout=25, proxies={"http": None, "https": None})
        csrf = r1.headers.get("x-csrf-token")
        if not csrf:
            return f"no_csrf:{r1.status_code}", None
        hdr2 = dict(hdr)
        hdr2["X-CSRF-TOKEN"] = csrf
        r2 = s.post(URL, headers=hdr2, timeout=25, proxies={"http": None, "https": None})
        tk = r2.headers.get("rbx-authentication-ticket")
        if tk:
            return "ticket_ok", tk
        return f"ticket_{r2.status_code}", (r2.text or "")[:100]
    except Exception as e:
        return f"err_{type(e).__name__}", None


def main():
    src = pathlib.Path(sys.argv[1])
    count = int(sys.argv[2]) if len(sys.argv) > 2 else 10
    start = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    rows = [l.strip() for l in src.read_text(encoding="utf-8").splitlines() if l.strip()]
    stats, got = {}, 0
    for line in rows[start:start + count]:
        user, pwd, ck = line.split(":", 2)
        res, info = ram_ticket(ck)
        stats[res] = stats.get(res, 0) + 1
        if info and res == "ticket_ok":
            got += 1
            print(f"  {user[:16]:17s} TICKET OK ({len(info)} chars)", flush=True)
        else:
            print(f"  {user[:16]:17s} {res} {str(info)[:60] if info else ''}", flush=True)
    print("\nsummary:", stats, "| tickets:", got)


if __name__ == "__main__":
    main()
