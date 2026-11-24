"""Manage the Adopt Me trade VIP servers (A / B / spare).

Roles live in trade_servers.json:
    {"A": {...}, "B": {...}, "spare": {...}, "retired": [ ...old entries... ]}

Commands:
    --create N     pick N unused, globalized accounts and give each a free server
    --check        health check; repair a dead owner cookie, promote a spare if needed
    --status       print role status only

Policy (user):
  * owners are reserved: never imported, stocked, pushed or sold
  * a dead owner cookie is refreshed with bonevn globalize (~50₫) first
  * if refresh fails or the server is gone, promote the spare and mint a new one
  * every change is appended to trade_servers_changes.log
Never prints links or cookies.
"""
import argparse
import json
import pathlib
import random
import re
import sys
import time

import requests

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import bonevn_to_farmsync as bv          # noqa: E402
import globalize_receivers as g          # noqa: E402

ELD = pathlib.Path(r"C:/Users/ADMIN/Desktop/Eldorado Uploader/eldorado")
OUT = ELD / "trade_servers.json"
LOG = ELD / "trade_servers_changes.log"
COOKIES = HERE / "trade_owner_cookies.json"
NEVER = ELD / "zerofarm_never_import.txt"

PLACE_ID = 920587237
UNIVERSE = 383310974
CREATE = f"https://games.roblox.com/v1/games/vip-servers/{UNIVERSE}"
HEX32 = re.compile(r"^[0-9a-f]{32}$")


def log(msg):
    line = time.strftime("%Y-%m-%d %H:%M:%S") + "  " + msg
    try:
        ELD.mkdir(parents=True, exist_ok=True)
        with open(LOG, "a", encoding="utf-8") as fh:
            fh.write(line + "\n")
    except Exception:
        pass
    print(msg)


def load_roles():
    if not OUT.exists():
        return {"A": {}, "B": {}, "spare": {}, "retired": []}
    d = json.loads(OUT.read_text(encoding="utf-8"))
    if isinstance(d, list):                 # legacy flat list
        return {"A": {}, "B": {}, "spare": {}, "retired": d}
    for k in ("A", "B", "spare"):
        d.setdefault(k, {})
    d.setdefault("retired", [])
    return d


def save_roles(roles):
    OUT.write_text(json.dumps(roles, indent=1), encoding="utf-8")


def owner_cookie(user):
    """Cached fresh cookie if we minted one, else the best from host records."""
    try:
        c = json.loads(COOKIES.read_text(encoding="utf-8"))
    except Exception:
        c = {}
    if c.get(user):
        return c[user]
    return (g.load_creds().get(user) or {}).get("cookie", "")


def cache_cookie(user, cookie):
    try:
        c = json.loads(COOKIES.read_text(encoding="utf-8"))
    except Exception:
        c = {}
    c[user] = cookie
    COOKIES.write_text(json.dumps(c, indent=1), encoding="utf-8")


def authed(user, cookie):
    if not cookie:
        return False
    try:
        r = requests.get("https://users.roblox.com/v1/users/authenticated",
                         headers={"Cookie": ".ROBLOSECURITY=" + cookie}, timeout=25)
        return r.status_code == 200 and r.json().get("name") == user
    except Exception:
        return False


def server_state(vid, cookie):
    try:
        r = requests.get(f"https://games.roblox.com/v1/vip-servers/{vid}",
                         headers={"Cookie": ".ROBLOSECURITY=" + cookie}, timeout=25)
        if r.status_code != 200:
            return None
        d = r.json()
        return {"active": d.get("active"), "name": d.get("name")}
    except Exception:
        return None


def make_share(vid, cookie):
    """PATCH a new join code, then read the 32-hex share link."""
    s = requests.Session()
    H = {"Cookie": ".ROBLOSECURITY=" + cookie}
    r = s.patch(f"https://games.roblox.com/v1/vip-servers/{vid}",
                headers=H, json={"newJoinCode": True}, timeout=30)
    if r.status_code == 403 and r.headers.get("x-csrf-token"):
        H["X-CSRF-TOKEN"] = r.headers["x-csrf-token"]
        r = s.patch(f"https://games.roblox.com/v1/vip-servers/{vid}",
                    headers=H, json={"newJoinCode": True}, timeout=30)
    v = s.get(f"https://games.roblox.com/v1/vip-servers/{vid}", headers=H, timeout=30)
    if v.status_code != 200:
        return ""
    link = v.json().get("link") or ""
    m = re.search(r"[?&]code=([0-9a-f]{32})", link)
    return link if m else ""


def create_server(user, cookie):
    s = requests.Session()
    H = {"Cookie": ".ROBLOSECURITY=" + cookie}
    r = s.post(CREATE, headers=H, json={"name": "trade", "expectedPrice": 0}, timeout=30)
    if r.status_code == 403 and r.headers.get("x-csrf-token"):
        H["X-CSRF-TOKEN"] = r.headers["x-csrf-token"]
        r = s.post(CREATE, headers=H, json={"name": "trade", "expectedPrice": 0}, timeout=30)
    if r.status_code != 200:
        return None, f"create HTTP {r.status_code}"
    d = r.json()
    vid = d.get("vipServerId")
    share = make_share(vid, cookie)
    if not share:
        return None, "no 32-hex share link"
    return {"username": user, "serverId": vid, "shareLink": share,
            "maxPlayers": d.get("maxPlayers") or 35}, ""


def reserved_names():
    roles = load_roles()
    names = {roles[r].get("username") for r in ("A", "B", "spare") if roles[r].get("username")}
    names |= {r.get("username") for r in roles.get("retired", []) if r.get("username")}
    return {n for n in names if n}


def candidates():
    creds = g.load_creds()
    banned = reserved_names()
    for p in ("zerofarm_skip.txt", "farmsync_block.txt", "farmsync_all.txt"):
        f = HERE / p
        if f.exists():
            banned |= {l.strip() for l in f.read_text(encoding="utf-8").splitlines() if l.strip()}
    if NEVER.exists():
        banned |= {l.strip() for l in NEVER.read_text(encoding="utf-8").splitlines() if l.strip()}
    zf = HERE / "zf_usernames_cache.json"
    if zf.exists():
        try:
            banned |= set(json.loads(zf.read_text(encoding="utf-8")))
        except Exception:
            pass
    pool = [u for u, r in creds.items()
            if r.get("cookie") and u not in banned and r.get("password")]
    random.shuffle(pool)
    return pool, creds


def cmd_create(n):
    roles = load_roles()
    pool, creds = candidates()
    made = []
    for u in pool:
        if len(made) >= n:
            break
        ck = creds[u]["cookie"]
        if not authed(u, ck):
            continue
        entry, err = create_server(u, ck)
        if err:
            log(f"create failed for {u}: {err}")
            continue
        made.append(entry)
        log(f"created server for {u} (id {entry['serverId']}, 32-hex link ok)")
    if made:
        # order: A = existing healthy spare, B = first new, spare = second new
        cur = roles.get("spare") or {}
        if cur.get("username"):
            roles["retired"].append({"username": cur.get("username"), "serverId": cur.get("serverId"),
                                     "note": "promoted to A"})
        roles["A"] = cur
        if len(made) >= 1:
            roles["B"] = made[0]
        if len(made) >= 2:
            roles["spare"] = made[1]
        save_roles(roles)
        reserve([m["username"] for m in made] + [roles["A"].get("username")])
    print(f"created {len(made)}; roles A={roles['A'].get('username')} "
          f"B={roles['B'].get('username')} spare={roles['spare'].get('username')}")
    return 0


def reserve(names):
    names = {n for n in names if n}
    for f in ("zerofarm_skip.txt", "farmsync_block.txt"):
        p = HERE / f
        have = set(p.read_text(encoding="utf-8").splitlines()) if p.exists() else set()
        have |= names
        p.write_text("\n".join(sorted(x for x in have if x)) + "\n", encoding="utf-8")
    log(f"reserved: {', '.join(sorted(names))}")


def resolve_share(code, cookie):
    """Is the share link still joinable? Independent of who owns it."""
    if not code or not cookie:
        return {}
    s = requests.Session()
    H = {"Cookie": ".ROBLOSECURITY=" + cookie}
    url = "https://apis.roblox.com/sharelinks/v1/resolve-link"
    body = {"linkType": "Server", "linkId": code}
    r = s.post(url, headers=H, json=body, timeout=25)
    if r.status_code == 403 and r.headers.get("x-csrf-token"):
        H["X-CSRF-TOKEN"] = r.headers["x-csrf-token"]
        r = s.post(url, headers=H, json=body, timeout=25)
    if r.status_code != 200:
        return {}
    return (r.json() or {}).get("privateServerInviteData") or {}


def any_live_cookie():
    """Any account with a working cookie can resolve a share link."""
    roles = load_roles()
    for role in ("A", "B", "spare"):
        u = (roles.get(role) or {}).get("username")
        if not u:
            continue
        ck = owner_cookie(u)
        if authed(u, ck):
            return ck
    pool, creds = candidates()
    for u in pool[:15]:
        if authed(u, creds[u]["cookie"]):
            return creds[u]["cookie"]
    return ""


def cmd_check():
    roles = load_roles()
    changed = []
    resolver = any_live_cookie()

    for role in ("A", "B", "spare"):
        ent = roles.get(role) or {}
        u, vid = ent.get("username"), ent.get("serverId")
        if not u or not vid:
            continue
        code = ""
        m = re.search(r"[?&]code=([0-9a-f]{32})", ent.get("shareLink") or "")
        if m:
            code = m.group(1)

        inv = resolve_share(code, resolver)
        joinable = str(inv.get("status", "")).lower() == "valid"
        owner_ck = owner_cookie(u)
        owner_ok = authed(u, owner_ck)
        active = None
        if owner_ok:
            st = server_state(vid, owner_ck)
            active = (st or {}).get("active")

        # a dead OWNER cookie does not break the server — only management access
        if joinable and active is not False:
            if not owner_ok:
                log(f"{role} owner {u}: link joinable but cookie dead -> refresh only")
                got = g.globalize([u], g.load_creds())
                if got.get(u):
                    cache_cookie(u, got[u])
                    log(f"{role} owner {u}: cookie refreshed (no switch)")
                else:
                    log(f"{role} owner {u}: refresh failed (server left as is)")
            continue

        changed.append(role)

    if changed:
        pool, creds = candidates()
        new = None
        for u in pool:
            if not authed(u, creds[u]["cookie"]):
                continue
            entry, err = create_server(u, creds[u]["cookie"])
            if err:
                continue
            new = entry
            break
        for role in changed:
            dead = roles.get(role) or {}
            roles.setdefault("retired", []).append(
                {"username": dead.get("username"), "serverId": dead.get("serverId"),
                 "note": f"{role} server not joinable / inactive"})
            if role == "A":
                roles["A"] = roles.get("B") or {}
                roles["B"] = roles.get("spare") or {}
                roles["spare"] = new or {}
            elif role == "B":
                roles["B"] = roles.get("spare") or {}
                roles["spare"] = new or {}
            else:
                roles["spare"] = new or {}
            log(f"switched {role}: old server unjoinable; new spare="
                f"{(new or {}).get('username')}")
        if new:
            reserve([new["username"]])
        save_roles(roles)
    print("roles: " + ", ".join(f"{r}={(roles.get(r) or {}).get('username')}"
                                for r in ("A", "B", "spare")) +
          (f" | changed: {','.join(changed)}" if changed else " | all healthy"))
    return 0


def cmd_status():
    roles = load_roles()
    for role in ("A", "B", "spare"):
        e = roles.get(role) or {}
        u, vid = e.get("username"), e.get("serverId")
        if not u:
            print(f"{role}: (empty)")
            continue
        ck = owner_cookie(u)
        ok = authed(u, ck)
        st = server_state(vid, ck) if ok else None
        print(f"{role}: {u} | cookie_alive={ok} | server_active={(st or {}).get('active')} | "
              f"hex32={bool(re.search(r'code=([0-9a-f]{32})', e.get('shareLink') or ''))}")
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--create", type=int, default=0)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--status", action="store_true")
    a = ap.parse_args()
    if a.create:
        return cmd_create(a.create)
    if a.check:
        return cmd_check()
    return cmd_status()


if __name__ == "__main__":
    sys.exit(main())
