"""Join a Roblox game with an exported account — no browser, no clicking Play.

Mints an authentication ticket over the US pool (the only combination that works
for these accounts), builds the same roblox-player: deep link the website's Play
button emits, and hands it to the installed client.

Usage:
    python join_game.py --place 920587237                # newest live account
    python join_game.py --place 920587237 --user NAME
    python join_game.py --place 920587237 --no-launch    # just print/build link
"""
import argparse
import re
import sys
import time
import urllib.parse
import uuid

import requests

BASE = "https://www.roblox.com"


def env_map():
    env = {}
    try:
        for line in open(".env", encoding="utf-8", errors="replace"):
            if "=" in line and not line.strip().startswith("#"):
                k, _, v = line.partition("=")
                env[k.strip()] = v.strip()
    except FileNotFoundError:
        pass
    return env


def proxies(n=3):
    import pathlib
    if pathlib.Path("vp_refill.py").exists():
        src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
        host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
        port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
        user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
        pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)
    else:
        # No generated refill script here: ask the panel for the gateway creds.
        key = ""
        for line in pathlib.Path("vaultproxies_key.txt").read_text(encoding="utf-8").splitlines():
            if line.strip().startswith("KEY="):
                key = line.split("=", 1)[1].strip()
                break
        r = __import__("requests").post(
            "https://vaultproxies.net/api/customer/proxies/generate",
            headers={"X-API-Key": key, "Content-Type": "application/json"},
            json={"service_id": 10730, "plan_key": "dc_unlim", "country": "us",
                  "protocol": "HTTP", "format": "ip:port:user:pass"}, timeout=60)
        line_out = r.json()["generation"]["output_line"]
        host, port, user, pwd = line_out.split(":")
    return [f"http://{user}-geo-us-sess-jn{i}-life-600:{pwd}@{host}:{port}"
            for i in range(n)]


def load_accounts():
    rows = []
    for path in ("bypass_result.txt", "created.txt"):
        try:
            for line in open(path, encoding="utf-8", errors="replace"):
                parts = line.rstrip("\n").split(":", 2)
                if len(parts) == 3 and "_|WARNING:" in parts[2] and len(parts[2]) > 200:
                    rows.append(parts)
        except FileNotFoundError:
            pass
    return rows


def mint(cookie, proxy):
    s = requests.Session()
    s.trust_env = False
    P = {"http": proxy, "https": proxy}
    lo = s.post("https://auth.roblox.com/v2/logout",
                cookies={".ROBLOSECURITY": cookie}, timeout=25, proxies=P)
    csrf = lo.headers.get("x-csrf-token")
    if not csrf:
        return None, f"csrf_{lo.status_code}"
    t = s.post("https://auth.roblox.com/v1/authentication-ticket",
               headers={"rbxauthenticationnegotiation": "1",
                        "referer": f"{BASE}/camel",
                        "Content-Type": "application/json",
                        "x-csrf-token": csrf},
               cookies={".ROBLOSECURITY": cookie}, timeout=25, proxies=P)
    ticket = t.headers.get("rbx-authentication-ticket")
    return (ticket, "ok") if ticket else (None, f"ticket_{t.status_code}")


def build_link(ticket, place_id):
    tracker = str(int(time.time() * 1000))[-15:]
    launcher = (f"{BASE}/Game/PlaceLauncher.ashx?request=RequestGame"
                f"&browserTrackerId={tracker}&placeId={place_id}"
                f"&isPlayTogetherGame=false&referredByPlayerId=0"
                f"&joinAttemptId={uuid.uuid4()}&joinAttemptOrigin=PlayButton")
    return ("roblox-player:1+launchmode:play"
            f"+gameinfo:{ticket}"
            f"+launchtime:{int(time.time() * 1000)}"
            f"+placelauncherurl:{urllib.parse.quote(launcher, safe='')}"
            f"+browsertrackerid:{tracker}"
            "+robloxLocale:en_us+gameLocale:en_us+channel:+LaunchExp:InApp")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--place", type=int, required=True)
    ap.add_argument("--user")
    ap.add_argument("--no-launch", action="store_true")
    args = ap.parse_args()

    accounts = load_accounts()
    if args.user:
        accounts = [a for a in accounts if a[0].lower() == args.user.lower()]
    if not accounts:
        sys.exit("no matching account")

    pool = proxies()
    ticket = None
    for i, (uname, _pwd, ck) in enumerate(reversed(accounts[-25:])):
        px = pool[i % len(pool)]
        try:
            r = requests.get("https://users.roblox.com/v1/users/authenticated",
                             cookies={".ROBLOSECURITY": ck},
                             proxies={"http": px, "https": px}, timeout=20)
            if not r.ok:
                continue
        except Exception:
            continue
        t, stage = mint(ck, px)
        if t:
            ticket, who = t, uname
            print(f"ticket ok for {uname} (id={r.json().get('id')})")
            break
        print(f"  {uname}: {stage}")
    if not ticket:
        sys.exit("could not mint a ticket for any account")

    link = build_link(ticket, args.place)
    with open("join_link.txt", "w", encoding="utf-8") as f:
        f.write(link)
    print(f"place={args.place} account={who} link_chars={len(link)}")
    print("link written to join_link.txt")
    if args.no_launch:
        return
    import subprocess
    subprocess.run(["schtasks", "/run", "/tn", "px-launch-join"], check=False)
    print("launch task triggered")


if __name__ == "__main__":
    main()
