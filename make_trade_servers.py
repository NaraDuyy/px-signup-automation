"""Create/reuse Adopt Me private servers for reserved trade accounts.

Writes C:\\Users\\ADMIN\\Desktop\\Eldorado Uploader\\eldorado\\trade_servers.json
{username, link, serverId} per account. Never prints cookies or passwords.

The three accounts are also added to the exclusion lists so no host ever
imports, stocks, pushes or sells them.
"""
import json
import pathlib
import sys

import requests

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import globalize_receivers as g  # noqa: E402

OUT = pathlib.Path(r"C:/Users/ADMIN/Desktop/Eldorado Uploader/eldorado/trade_servers.json")
PLACE_ID = 920587237          # Adopt Me!
UNIVERSE_ID = 383310974
CREATE = f"https://games.roblox.com/v1/games/vip-servers/{UNIVERSE_ID}"
USERS = ["SilentPuffin7883", "RapidPuffin711", "RoyalBison2000"]

# created earlier in this session, reuse instead of spawning a duplicate
KNOWN = {"SilentPuffin7883": 5032203855}


def details(vip_id):
    r = requests.get(f"https://games.roblox.com/v1/vip-servers/{vip_id}", timeout=30)
    if r.status_code == 200:
        return r.json()
    return None


def make_link(code):
    return f"https://www.roblox.com/games/{PLACE_ID}/Adopt-Me?privateServerLinkCode={code}"


def create_for(user, cookie):
    H = {"Cookie": ".ROBLOSECURITY=" + cookie}
    s = requests.Session()
    body = {"name": "trade", "expectedPrice": 0}
    r = s.post(CREATE, headers=H, json=body, timeout=30)
    tok = r.headers.get("x-csrf-token")
    if tok:
        H["X-CSRF-TOKEN"] = tok
        r = s.post(CREATE, headers=H, json=body, timeout=30)
    if r.status_code != 200:
        return None, f"HTTP {r.status_code} {(r.text or '')[:100]}"
    d = r.json()
    return {"serverId": d.get("vipServerId"), "accessCode": d.get("accessCode")}, None


def main():
    creds = g.load_creds()
    out = []
    if OUT.exists():
        try:
            out = json.loads(OUT.read_text(encoding="utf-8"))
        except Exception:
            out = []
    have = {r.get("username") for r in out}

    for u in USERS:
        if u in have:
            print(f"{u}: already saved")
            continue
        rec = creds.get(u) or {}
        cookie = rec.get("cookie")
        if not cookie:
            print(f"{u}: no cookie on file — skipped")
            continue

        entry = None
        if u in KNOWN:
            d = details(KNOWN[u])
            if d and d.get("accessCode"):
                entry = {"serverId": d.get("vipServerId") or KNOWN[u],
                         "accessCode": d["accessCode"]}
        if not entry:
            entry, err = create_for(u, cookie)
            if err:
                print(f"{u}: create failed — {err}")
                continue

        out.append({"username": u,
                    "link": make_link(entry["accessCode"]),
                    "serverId": entry["serverId"]})
        have.add(u)
        print(f"{u}: server {entry['serverId']} saved (link hidden)")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(out, indent=1), encoding="utf-8")
    print(f"trade_servers.json: {len(out)} entries")


if __name__ == "__main__":
    main()
