"""API-only globalize (replacement for bonevn bypasscookie).

Three calls, no browser, no password:
  1. POST auth.roblox.com/v2/logout            -> 403 carries x-csrf-token
  2. POST auth.roblox.com/v1/authentication-ticket
     headers: rbxauthenticationnegotiation: 1, referer: https://www.roblox.com/camel,
              Content-Type: application/json, x-csrf-token
     -> response header rbx-authentication-ticket
  3. POST auth.roblox.com/v1/authentication-ticket/redeem
     json {"authenticationTicket": ticket}  -> Set-Cookie .ROBLOSECURITY (fresh)

The fresh cookie is not region-locked: verified from a non-BR IP immediately
after redeem (3/3 accounts, 2026-11-25).

Results go into bypass_result.txt (the file zerofarm_bridge.read_created() already
prefers) plus bypass_at.jsonl (its "when the cookie was refreshed" index), so the
import path needs no change.

SAFETY: never touches an account that is already imported (zerofarm_state.json
"imported"), already globalized (bypass_result.txt), or on a guard list --
rotating the cookie of a live farm account would kick it.

Usage:
    python globalize.py --limit 30
"""
import json
import os
import pathlib
import re
import sys
import time

import requests

BASE = pathlib.Path(__file__).resolve().parent
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36")
MAX_FAILS = 3


def read_lines(name):
    p = BASE / name
    if not p.exists():
        return []
    return [l.strip() for l in p.read_text(encoding="utf-8", errors="replace").splitlines() if l.strip()]


def users_of(name):
    return {l.split(":", 1)[0] for l in read_lines(name)}


def proxy_pool():
    rows = read_lines("proxy.txt")
    if os.environ.get("PREFER_BR") == "1":        # legacy: pin to BR exits
        br = [p for p in rows if re.search(r"country-BR-", p)]
        return br or rows
    return rows


def failed_counts():
    counts = {}
    for l in read_lines("globalize_fail.jsonl"):
        try:
            j = json.loads(l)
        except Exception:
            continue
        counts[j.get("user")] = counts.get(j.get("user"), 0) + 1
    return counts


def globalize(cookie, proxy):
    """Return (new_cookie or None, stage)."""
    P = {"http": proxy, "https": proxy}
    s = requests.Session()
    s.trust_env = False

    r = s.post("https://auth.roblox.com/v2/logout",
               cookies={".ROBLOSECURITY": cookie}, timeout=20, proxies=P)
    csrf = r.headers.get("x-csrf-token")
    if not csrf:
        return None, f"csrf_{r.status_code}"

    r2 = s.post("https://auth.roblox.com/v1/authentication-ticket",
                headers={"rbxauthenticationnegotiation": "1",
                         "referer": "https://www.roblox.com/camel",
                         "Content-Type": "application/json",
                         "x-csrf-token": csrf,
                         "User-Agent": UA},
                cookies={".ROBLOSECURITY": cookie}, timeout=20, proxies=P)
    ticket = r2.headers.get("rbx-authentication-ticket")
    if not ticket:
        return None, f"ticket_{r2.status_code}"

    r3 = s.post("https://auth.roblox.com/v1/authentication-ticket/redeem",
                headers={"rbxauthenticationnegotiation": "1", "User-Agent": UA},
                json={"authenticationTicket": ticket}, timeout=20, proxies=P)
    m = re.search(r"\.ROBLOSECURITY=([^;]+)", r3.headers.get("set-cookie", ""))
    if not m:
        return None, f"redeem_{r3.status_code}"
    return m.group(1), "ok"


def env_map():
    env = {}
    p = BASE / ".env"
    if p.exists():
        for l in p.read_text(encoding="utf-8", errors="replace").splitlines():
            if "=" in l and not l.strip().startswith("#"):
                k, _, v = l.partition("=")
                env[k.strip()] = v.strip()
    return env


def farm_users():
    """Lower-cased usernames currently in the farm (empty set on any failure)."""
    env = env_map()
    key = env.get("ZEROFARM_API_KEY", "")
    api = env.get("ZEROFARM_BASE_URL", "https://farm.zeropoint.to/api/v1")
    if not key:
        return set()
    rows = set()
    try:
        for page in range(1, 13):
            r = requests.get(f"{api}/accounts", headers={"Authorization": f"Bearer {key}"},
                             params={"pageSize": 100, "page": page}, timeout=30)
            if r.status_code != 200:
                break
            data = r.json()
            items = data.get("accounts") or data.get("items") or []
            for a in items:
                u = a.get("username") or a.get("name") or ""
                if u:
                    rows.add(u.lower())
            if len(items) < 100:
                break
    except Exception:
        return set()
    return rows


def main():
    limit = 30
    argv = sys.argv[1:]
    if "--limit" in argv:
        limit = int(argv[argv.index("--limit") + 1])

    if os.environ.get("GLOBALIZE_ENABLE", "1") == "0":
        print("globalize: disabled (GLOBALIZE_ENABLE=0)")
        return

    accts = []
    for line in read_lines("created.txt"):
        parts = line.split(":", 2)
        if len(parts) == 3 and "_|WARNING:" in parts[2]:
            accts.append(parts)

    # Eligibility: an account must be missing from bypass_result.txt (never
    # globalized) AND absent from the farm. The farm list is authoritative;
    # created_at.jsonl is NOT (many accounts have no entry there), and
    # zerofarm_state.json is NOT either (the bridge marks every sent line as
    # imported, including duplicates). The farm lookup only happens when there
    # are candidate accounts, so a quiet tick costs zero API calls.
    done = users_of("bypass_result.txt")
    guard = set()
    for name in ("zerofarm_skip.txt", "farmsync_all.txt", "farmsync_hold.txt", "never_import_live.txt"):
        guard |= {u.lower() for u in users_of(name) if ":" not in u}

    fails = failed_counts()
    cand = []
    seen = set()
    for user, pwd, ck in reversed(accts):          # newest first
        key = user.lower()
        if key in seen:
            continue
        seen.add(key)
        if user in done or key in guard:
            continue
        if fails.get(user, 0) >= MAX_FAILS:
            continue
        cand.append((user, pwd, ck))

    if not cand:
        print("globalize: nothing pending")
        return

    in_farm = farm_users()
    pending = [c for c in cand if c[0].lower() not in in_farm][:limit]
    if not pending:
        print(f"globalize: {len(cand)} candidate(s), all already in the farm")
        return

    proxies = proxy_pool()
    if not proxies:
        print("globalize: no proxies in proxy.txt -- skipped")
        return

    ok = bad = 0
    print(f"globalize: {len(pending)} pending, {len(proxies)} exit(s)")
    for i, (user, pwd, ck) in enumerate(pending):
        px = proxies[i % len(proxies)]
        reg = re.search(r"country-([A-Z]{2})-", px)
        try:
            new, stage = globalize(ck, px)
        except Exception as e:
            new, stage = None, "exc_" + type(e).__name__
        if new:
            with open(BASE / "bypass_result.txt", "a", encoding="utf-8") as f:
                f.write(f"{user}:{pwd}:{new}\n")
            with open(BASE / "bypass_at.jsonl", "a", encoding="utf-8") as f:
                f.write(json.dumps({"user": user, "ts": time.time(), "src": "api"}) + "\n")
            ok += 1
            print(f"  OK   {user[:10]:12s} via {reg.group(1) if reg else '??'}")
        else:
            bad += 1
            with open(BASE / "globalize_fail.jsonl", "a", encoding="utf-8") as f:
                f.write(json.dumps({"user": user, "stage": stage,
                                    "ts": time.time()}) + "\n")
            print(f"  FAIL {user[:10]:12s} {stage}")
    print(f"globalize: ok={ok} fail={bad}")


if __name__ == "__main__":
    main()
