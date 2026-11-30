"""Mint a ticket and launch the client in the same breath.

Roblox authentication tickets are short-lived, so building the link in one call
and launching it in another is enough to get 'Authentication Failed'. This does
both back to back, then reports the client process and window title.
"""
import subprocess
import sys
import time

import join_game as J

PLACE = int(sys.argv[1]) if len(sys.argv) > 1 else 920587237

accounts = J.load_accounts()
pool = J.proxies()
ticket = who = uid = None
for i, (uname, _pwd, ck) in enumerate(reversed(accounts[-25:])):
    px = pool[i % len(pool)]
    try:
        r = J.requests.get("https://users.roblox.com/v1/users/authenticated",
                           cookies={".ROBLOSECURITY": ck},
                           proxies={"http": px, "https": px}, timeout=15)
        if not r.ok:
            continue
    except Exception:
        continue
    t, stage = J.mint(ck, px)
    if t:
        ticket, who, uid = t, uname, r.json().get("id")
        break

if not ticket:
    sys.exit("no ticket")

link = J.build_link(ticket, PLACE)
print(f"account={who} id={uid} place={PLACE}")
print("launching now (same second as mint)...")
subprocess.run(["powershell", "-NoProfile", "-Command",
                f"Start-Process '{link}'"], check=False)
time.sleep(25)
out = subprocess.run(["powershell", "-NoProfile", "-Command",
                      "@(Get-Process RobloxPlayerBeta -EA SilentlyContinue).Count"],
                     capture_output=True, text=True).stdout.strip()
print("roblox_procs_after_25s =", out)
title = subprocess.run(["powershell", "-NoProfile", "-Command",
                        "(Get-Process RobloxPlayerBeta -EA SilentlyContinue | Select-Object -First 1).MainWindowTitle"],
                       capture_output=True, text=True).stdout.strip()
print("window_title =", title or "(none)")
print("USER_ID", uid)
