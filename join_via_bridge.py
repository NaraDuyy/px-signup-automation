"""Join through the local SOCKS5 bridge so mint and redeem share one exit IP.

Every request here (auth check, ticket, presence) goes through 127.0.0.1:1080,
which relays to the US gateway on a single sticky session. Proxifier sends the
Roblox client through the same bridge, so the client's redeem comes from the
exact IP that minted the ticket.
"""
import subprocess
import sys
import time

import requests

BRIDGE = "socks5h://127.0.0.1:1080"
P = {"http": BRIDGE, "https": BRIDGE}
PLACE = int(sys.argv[1]) if len(sys.argv) > 1 else 920587237
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/141.0.0.0 Safari/537.36 Edg/141.0.0.0")

rows = []
for line in open("created.txt", encoding="utf-8", errors="replace"):
    parts = line.rstrip("\n").split(":", 2)
    if len(parts) == 3 and "_|WARNING:" in parts[2]:
        rows.append(parts)

who = ck = uid = None
for uname, _pwd, cookie in reversed(rows[-20:]):
    try:
        r = requests.get("https://users.roblox.com/v1/users/authenticated",
                         cookies={".ROBLOSECURITY": cookie},
                         proxies=P, timeout=25)
        if r.ok:
            who, ck, uid = uname, cookie, r.json().get("id")
            break
    except Exception:
        continue
if not ck:
    sys.exit("no live account via bridge")

print(f"account={who} id={uid}")
print("exit ip:", requests.get("https://ipinfo.io/ip", proxies=P, timeout=25).text.strip())

s = requests.Session()
s.trust_env = False
lo = s.post("https://auth.roblox.com/v2/logout",
            cookies={".ROBLOSECURITY": ck}, timeout=25, proxies=P)
csrf = lo.headers.get("x-csrf-token")
if not csrf:
    sys.exit(f"no csrf ({lo.status_code})")
t = s.post("https://auth.roblox.com/v1/authentication-ticket",
           headers={"rbxauthenticationnegotiation": "1",
                    "referer": "https://www.roblox.com/camel",
                    "Content-Type": "application/json",
                    "x-csrf-token": csrf, "User-Agent": UA},
           cookies={".ROBLOSECURITY": ck}, timeout=25, proxies=P)
ticket = t.headers.get("rbx-authentication-ticket")
print(f"ticket: {t.status_code} header={'YES' if ticket else 'no'}")
if not ticket:
    sys.exit("mint failed")

import urllib.parse, uuid  # noqa: E402
tracker = str(int(time.time() * 1000))[-15:]
launcher = ("https://www.roblox.com/Game/PlaceLauncher.ashx?request=RequestGame"
            f"&browserTrackerId={tracker}&placeId={PLACE}"
            f"&isPlayTogetherGame=false&referredByPlayerId=0"
            f"&joinAttemptId={uuid.uuid4()}&joinAttemptOrigin=PlayButton")
link = ("roblox-player:1+launchmode:play"
        f"+gameinfo:{ticket}+launchtime:{int(time.time() * 1000)}"
        f"+placelauncherurl:{urllib.parse.quote(launcher, safe='')}"
        f"+browsertrackerid:{tracker}"
        "+robloxLocale:en_us+gameLocale:en_us+channel:+LaunchExp:InApp")

print("launching client (Proxifier routes it through the same IP)...")
subprocess.run(["powershell", "-NoProfile", "-Command", f"Start-Process '{link}'"], check=False)
time.sleep(30)

out = subprocess.run(["powershell", "-NoProfile", "-Command",
                      "@(Get-Process RobloxPlayerBeta -EA SilentlyContinue).Count"],
                     capture_output=True, text=True).stdout.strip()
print("roblox_procs =", out)

r = s.post("https://presence.roblox.com/v1/presence/users",
           headers={"x-csrf-token": csrf},
           json={"userIds": [uid]}, timeout=25, proxies=P)
print("presence http:", r.status_code)
try:
    for p in r.json().get("userPresences", []):
        print("  type=", p.get("userPresenceType"), "place=", p.get("placeId"),
              "universe=", p.get("universeId"), "last=", p.get("lastLocation"))
except Exception:
    print("  body:", r.text[:200])
print("USER", who, uid)
