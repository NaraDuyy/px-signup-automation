"""Import created accounts into ZeroFarm folders (and optionally onto a rental).

ZeroFarm holds accounts in folders; a rental rents farming tabs for one game
(`adoptme`, `mm2`, `bloxfruits`, `tapsim`) and pulls accounts from folders.

This bridge mirrors bonevn_to_farmsync.py: it reads created.txt, imports any
account it has not imported before into the configured folder, and remembers
what it did in zerofarm_state.json. Folder ids are resolved by NAME (so "Adopt
Me" and "MM2" work regardless of case) and created when missing.

Usage:
  py -3 -u zerofarm_bridge.py --list                 # folders + rentals + balance
  py -3 -u zerofarm_bridge.py --import               # import new accounts
  py -3 -u zerofarm_bridge.py --import --folder "Adopt Me"
  py -3 -u zerofarm_bridge.py --fill <rentalId> --folder "MM2"
"""
import argparse
import json
import os
import pathlib
import random
import sys
import time

import requests

HERE = pathlib.Path(__file__).parent
STATE = HERE / "zerofarm_state.json"
BASE = os.environ.get("ZEROFARM_BASE_URL", "https://farm.zeropoint.to/api/v1")

try:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
except Exception:
    pass


def load_env():
    for name in (".env", "px.env"):
        p = HERE / name
        if not p.exists():
            continue
        for line in p.read_text(encoding="utf-8", errors="replace").splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, _, v = line.partition("=")
                os.environ.setdefault(k.strip(), v.strip())


def key():
    k = os.environ.get("ZEROFARM_API_KEY", "").strip()
    if not k:
        raise SystemExit("ZEROFARM_API_KEY is not set — add it to .env first")
    return k


def _meter(method, path, code):
    """Append one line per ZeroFarm call so the real rate is measurable.

    Estimating from the schedule was wrong before (the 5-min sweep did a full
    /accounts pagination on every tick). zf_calls.jsonl answers "how many
    requests per hour" with counts, not arithmetic.
    """
    try:
        with open(HERE / "zf_calls.jsonl", "a", encoding="utf-8") as fh:
            fh.write(json.dumps({"ts": time.time(), "m": method,
                                 "p": path.split("?")[0], "c": code}) + "\n")
    except Exception:
        pass


def _recent(window=3600):
    """Requests actually sent in the window (deferrals don't count)."""
    p = HERE / "zf_calls.jsonl"
    if not p.exists():
        return 0
    now, n = time.time(), 0
    try:
        for line in p.read_text(encoding="utf-8", errors="replace").splitlines()[-4000:]:
            try:
                d = json.loads(line)
            except Exception:
                continue
            if d.get("c") == "DEFERRED":
                continue
            if now - float(d.get("ts") or 0) <= window:
                n += 1
    except Exception:
        return 0
    return n


def api(method, path, **kwargs):
    # Hard hourly ceiling. 11 hosts x 30 = 330/h, inside the 300-350 ask.
    # Over budget the call is skipped (not sent) and the caller retries on its
    # next tick — import_if_new already treats that as "pending".
    cap = int(os.environ.get("ZF_MAX_PER_HOUR", "0") or 0)
    if cap and _recent() >= cap:
        _meter(method, path, "DEFERRED")
        raise SystemExit(f"{method} {path} -> deferred: hourly ceiling {cap} reached")
    headers = {"Authorization": f"Bearer {key()}", "Content-Type": "application/json"}
    try:
        r = requests.request(method, BASE + path, headers=headers, timeout=60, **kwargs)
    except Exception:
        _meter(method, path, "NETERR")
        raise
    _meter(method, path, r.status_code)
    if r.status_code >= 400:
        try:
            detail = r.json().get("error", {})
        except Exception:
            detail = r.text[:200]
        raise SystemExit(f"{method} {path} -> {r.status_code} {detail}")
    return r.json() if r.content else {}


def folders():
    data = api("GET", "/folders")
    return data if isinstance(data, list) else (data.get("folders") or [])


def ensure_folder(name, create=True):
    wanted = name.strip().lower()
    for f in folders():
        if (f.get("name") or "").strip().lower() == wanted:
            return f["id"], f["name"]
    if not create:
        raise SystemExit(f"folder {name!r} not found")
    made = api("POST", "/folders", json={"name": name})
    return made.get("id") or made.get("folder", {}).get("id"), name


def read_created():
    """Accounts from created.txt, with the post-bypass cookie when one exists.

    bonevn's bypass logs in from its own exit and ROTATES .ROBLOSECURITY, so the
    signup cookie is dead by the time an account is imported; bypass_result.txt
    holds the refreshed one.
    """
    def parse(path):
        rows = {}
        p = HERE / path
        if not p.exists():
            return rows
        for line in p.read_text(encoding="utf-8", errors="replace").splitlines():
            line = line.strip()
            if "_|WARNING:" not in line:
                continue
            parts = line.split(":", 2)
            if len(parts) == 3:
                rows[parts[0]] = f"{parts[0]}:{parts[1]}:{parts[2]}"
        return rows

    base = parse("created.txt")
    fresh = parse("bypass_result.txt")
    if fresh:
        print(f"using post-bypass cookies for {len(set(base) & set(fresh))} accounts")
    base.update({u: line for u, line in fresh.items() if u in base})
    # With the bypass enabled, ONLY globalized accounts may be imported: a
    # signup cookie imported before its bypass settles is dead on arrival (the
    # farm logs in from NL and the account was created elsewhere).
    if os.environ.get("ZEROFARM_REQUIRE_BYPASS") == "1":
        before_b = len(base)
        base = {u: line for u, line in base.items() if u in fresh}
        if before_b != len(base):
            print(f"waiting on bypass for {before_b - len(base)} account(s)")
    # Accounts parked in the Farmsync receiver folder must NOT also go to
    # ZeroFarm — farmsync_refill.py records them in farmsync_hold.txt.
    hold = HERE / "farmsync_hold.txt"
    if hold.exists():
        parked = {l.strip() for l in hold.read_text(encoding="utf-8").splitlines() if l.strip()}
        if parked:
            before = len(base)
            base = {u: line for u, line in base.items() if u not in parked}
            if before != len(base):
                print(f"skipping {before - len(base)} account(s) parked in farmsync")
    # Bypass-era accounts face-lock at ~80% on join; never import them.
    skip = HERE / "zerofarm_skip.txt"
    if skip.exists():
        banned = {l.strip() for l in skip.read_text(encoding="utf-8").splitlines() if l.strip()}
        if banned:
            before = len(base)
            base = {u: line for u, line in base.items() if u not in banned}
            if before != len(base):
                print(f"skipping {before - len(base)} bypass-era account(s)")
    # Any account that lives in FarmSync must never be imported here: two farms
    # logging in at once gets the session kicked ("same account launched
    # experience from different device") and the sender never stays in game.
    fs_all = HERE / "farmsync_all.txt"
    if fs_all.exists():
        theirs = {l.strip() for l in fs_all.read_text(encoding="utf-8").splitlines() if l.strip()}
        if theirs:
            before = len(base)
            base = {u: line for u, line in base.items() if u not in theirs}
            if before != len(base):
                print(f"skipping {before - len(base)} account(s) already in farmsync")
    # LIVE FarmSync membership (not a cache). The sender adds an account to
    # FarmSync BEFORE deleting it from ZeroFarm, so this closes the re-add race:
    # by the time the panel copy disappears, the FarmSync copy already exists.
    if os.environ.get("ZEROFARM_LIVE_GUARD", "1") == "1":
        try:
            import bonevn_to_farmsync as bv
            d = bv.requests.get(f"{bv.FS}/api/self/accounts", headers=bv.FS_HDR, timeout=40).json()
            rows = d if isinstance(d, list) else (d.get("accounts") or d.get("data") or [])
            live = {a.get("username") for a in rows if a.get("username")}
            if live:
                before_live = len(base)
                base = {u: line for u, line in base.items() if u not in live}
                if before_live != len(base):
                    print(f"skipping {before_live - len(base)} account(s) live in farmsync")
        except Exception as e:
            # fail CLOSED: if membership cannot be checked, import nothing this tick
            print(f"live farmsync check failed ({type(e).__name__}) — importing nothing")
            return []

    # Freshest ex-sender list, pushed to every host each minute.
    for fname in ("never_import_live.txt", "farmsync_all.txt"):
        p = HERE / fname
        if not p.exists():
            continue
        names = {l.strip() for l in p.read_text(encoding="utf-8").splitlines() if l.strip()}
        if names:
            before_n = len(base)
            base = {u: line for u, line in base.items() if u not in names}
            if before_n != len(base):
                print(f"skipping {before_n - len(base)} account(s) from {fname}")
    # Join gate: an account may only enter ZeroFarm after the local client has
    # actually joined with it (Captcha V2 handled).  Without this, accounts that
    # never clear the challenge land on the panel as "Captcha V2 (403)" and burn
    # the rental.  join_pass.txt is produced by join_verify.py on the host PC and
    # pushed to every signup host.
    if os.environ.get("ZEROFARM_REQUIRE_JOIN", "0") == "1":
        jp = HERE / "join_pass.txt"
        passed = set()
        if jp.exists():
            passed = {l.split(":", 1)[0].strip()
                      for l in jp.read_text(encoding="utf-8", errors="replace").splitlines()
                      if l.strip()}
        before_j = len(base)
        base = {u: line for u, line in base.items() if u in passed}
        if before_j != len(base):
            print(f"join gate: {before_j - len(base)} account(s) waiting for a join pass")
        elif not passed:
            print("join gate: no join_pass.txt yet — importing nothing")
            return []
    return [(u, line) for u, line in base.items()]


USERS_CACHE = HERE / "zf_users_cache.json"


def _users_cache_add(users):
    """Our own imports go into the cached server list at once (no re-read needed to see them)."""
    try:
        c = json.loads(USERS_CACHE.read_text(encoding="utf-8"))
        c["names"] = sorted(set(c.get("names") or []) | set(users))
        USERS_CACHE.write_text(json.dumps(c), encoding="utf-8")
    except Exception:
        pass


def server_users():
    """Every username already on ZeroFarm (so re-imports are safe and self-healing).

    2026-11-23 (user OK): the full /accounts pagination (~5 calls at 476 accounts) ran on EVERY import tick and ate the
    30-calls/h budget (08:00 hour: 92 of 113 fleet calls were GET /accounts, 2 were imports) -> new accounts waited
    hours to be imported.  The list is now cached for ZF_USERS_CACHE_S seconds (default 1800) in zf_users_cache.json;
    our own imports are added to the cache right away.  An account deleted from ZeroFarm is seen at the next refresh.
    """
    ttl = int(os.environ.get("ZF_USERS_CACHE_S", "1800") or 0)
    c = None
    try:
        c = json.loads(USERS_CACHE.read_text(encoding="utf-8"))
    except Exception:
        c = None
    if ttl > 0 and c and time.time() - float(c.get("ts") or 0) < ttl:
        return set(c.get("names") or [])
    # v2 (2026-11-23 09:30): a refresh is ~5 pages.  With the hour already full, the 5th page was DEFERRED, the whole
    # read was thrown away and the cache never got written (09:04 on .139: 4 pages 200 + 1 DEFERRED).  Start a full
    # read only when the hourly budget can finish it (+1 call left for the import); otherwise use the last list.
    cap = int(os.environ.get("ZF_MAX_PER_HOUR", "0") or 0)
    pages = max(1, -(-int((c or {}).get("total") or 600) // 100))
    if cap and cap - _recent() < pages + 1:
        if c and c.get("names"):
            print(f"  account list cache is {int((time.time() - float(c.get('ts') or 0)) / 60)} min old; "
                  f"not enough hourly budget for a {pages}-page refresh -> using it")
            return set(c.get("names") or [])
        raise SystemExit(f"GET /accounts -> deferred: a {pages}-page list read does not fit the hourly ceiling {cap} yet")
    names = set()
    total = 0
    page = 1
    while True:
        d = api("GET", "/accounts", params={"pageSize": 100, "page": page})
        items = d.get("accounts") or d.get("items") or []
        for a in items:
            if a.get("username"):
                names.add(a["username"])
        total = d.get("total") or 0
        if not items or page * 100 >= total:
            break
        page += 1
    try:
        USERS_CACHE.write_text(json.dumps({"ts": time.time(), "names": sorted(names), "total": total}), encoding="utf-8")
    except Exception:
        pass
    return names


def load_state():
    if STATE.exists():
        try:
            return json.loads(STATE.read_text(encoding="utf-8"))
        except Exception:
            pass
    return {"imported": {}, "folders": {}}


def save_state(state):
    STATE.write_text(json.dumps(state, indent=2)[:2_000_000], encoding="utf-8")


def cmd_list():
    me = api("GET", "/me")
    cur = me.get("currency", "?")
    bal = me.get("balanceMinor", 0)
    print(f"account: {me.get('name', '?')} | {cur} balance {bal/100:.2f}")
    print("folders:")
    for f in folders():
        c = f.get("counts") or {}
        print(f"  {f['id']:>26}  {(f.get('name') or '?'):16} total={c.get('total', 0):<5} "
              f"idle={c.get('idle', 0):<5} running={c.get('running', 0):<5} "
              f"issue={c.get('issue', 0)}")
    print("rentals:")
    for r in api("GET", "/rentals").get("rentals", []) or []:
        print(f"  {r.get('id'):>26}  {r.get('game', '?'):10} tabs={r.get('tabs', '?')} "
              f"ends={r.get('endsAt', r.get('periodEnd', '?'))}")


REST2_MIN, REST2_MAX = 20 * 60, 40 * 60    # post-bypass hold before the import
# 2026-11-25: measured on 117 farm accounts -- every account younger than ~3 h
# was "Join failed: Captcha V2 (403)", and every running account was >44 h old.
# IMPORT_AGE_MIN_H / IMPORT_AGE_MAX_H let the import hold accounts for hours
# instead of minutes (the same gate, just a longer target).
if os.environ.get("IMPORT_AGE_MIN_H"):
    REST2_MIN = float(os.environ["IMPORT_AGE_MIN_H"]) * 3600
if os.environ.get("IMPORT_AGE_MAX_H"):
    REST2_MAX = float(os.environ["IMPORT_AGE_MAX_H"]) * 3600
if REST2_MAX < REST2_MIN:
    REST2_MAX = REST2_MIN


def load_bypass_times():
    """When each account's cookie was globalized (bypass_at.jsonl)."""
    p = HERE / "bypass_at.jsonl"
    out = {}
    if p.exists():
        for line in p.read_text(encoding="utf-8", errors="replace").splitlines():
            try:
                d = json.loads(line)
                out[d["user"]] = float(d["ts"])
            except Exception:
                continue
    return out


def parse_fresh():
    """Usernames whose cookie bonevn has already refreshed (the live ones)."""
    p = HERE / "bypass_result.txt"
    if not p.exists():
        return {}
    out = {}
    for line in p.read_text(encoding="utf-8", errors="replace").splitlines():
        if "_|WARNING:" in line:
            out[line.split(":", 1)[0]] = line.strip()
    return out


def server_accounts():
    """Every account on ZeroFarm: username -> dict(id, status)."""
    rows, page = {}, 1
    while True:
        d = api("GET", "/accounts", params={"pageSize": 100, "page": page})
        items = d.get("accounts") or d.get("items") or []
        for a in items:
            if a.get("username"):
                rows[a["username"]] = a
        if not items or page * 100 >= (d.get("total") or 0):
            break
        page += 1
    return rows


def cmd_fill_idle(folder_name, rental_id=None):
    """Move IDLE accounts onto the rental so they start farming.

    Moves by explicit ids, so running accounts are untouched — unlike a blanket
    fill, which restarts the whole account group on the box.
    """
    rental = (rental_id or os.environ.get("ZEROFARM_FILL_RENTAL", "")).strip()
    if not rental:
        print("no rental configured")
        return 0
    accts = server_accounts()
    idle = [a["id"] for a in accts.values()
            if a.get("status") == "idle" and a.get("rentalId") is None]
    if not idle:
        print("no idle accounts to move")
        return 0
    try:
        ins = api("GET", f"/rentals/{rental}/insights")
        c = ins.get("counts") or {}
        tabs = (ins.get("rental") or {}).get("tabs") or 0
        on_rental = sum(int(c.get(k) or 0) for k in ("running", "waiting", "issue"))
        free = max(0, int(tabs) - on_rental)
    except Exception:
        free = len(idle)
    take = idle[:free] if free else []
    if not take:
        print(f"rental {rental} has no free tabs ({on_rental}/{tabs})")
        return 0
    res = api("POST", "/accounts/move", json={"ids": take, "rentalId": rental})
    print(f"moved {len(take)} idle account(s) onto {rental} (free tabs were {free}): {res}")
    return 0


def cmd_revive(folder_name, wait_min=10, limit=0):
    """Dead/401 accounts: ask bonevn getcookie for a fresh cookie, then swap them in.

    A 401 means the stored .ROBLOSECURITY was rotated (usually by an earlier
    bypass login). getcookie logs in with user:pass and returns a live cookie,
    which we write to bypass_result.txt, then replace the dead account.

    OFF BY DEFAULT: bonevn getcookie is 150₫ per account and the user asked for
    it to stay disabled. Set BONEVN_GETCOOKIE=1 to re-enable.
    """
    if os.environ.get("BONEVN_GETCOOKIE", "0") != "1":
        print("revive disabled (BONEVN_GETCOOKIE=0): skipping bonevn getcookie", flush=True)
        return 0
    import bonevn_to_farmsync as bv

    fid, fname = ensure_folder(folder_name)
    accts = server_accounts()
    dead = {u: a for u, a in accts.items() if a.get("status") in ("dead", "error")}
    if limit and len(dead) > limit:
        for _u in sorted(dead)[limit:]:
            dead.pop(_u, None)
        print(f"capping this revive at {limit} account(s)", flush=True)
    if not dead:
        print("no dead/error accounts to revive")
        return 0

    creds = {}
    for line in (HERE / "created.txt").read_text(encoding="utf-8", errors="replace").splitlines():
        parts = line.strip().split(":", 2)
        if len(parts) == 3:
            creds[parts[0]] = parts[1]
    pairs = [f"{u}:{creds[u]}" for u in dead if u in creds]
    if not pairs:
        print("no passwords on file for the dead accounts")
        return 1
    print(f"{len(dead)} dead/error | requesting getcookie for {len(pairs)}", flush=True)

    import uuid
    r = bv.requests.post(f"{bv.BONE}/v1/orders",
                         headers={**bv.BONE_HDR, "Idempotency-Key": str(uuid.uuid4())},
                         json={"service": "getcookie", "accounts": pairs}, timeout=60)
    print(r.status_code, r.text[:160], flush=True)
    oid = (r.json() or {}).get("order_id")
    if not oid:
        return 1

    deadline = time.time() + wait_min * 60
    items = []
    while time.time() < deadline:
        time.sleep(20)
        j = bv.requests.get(f"{bv.BONE}/v1/orders/{oid}", headers=bv.BONE_HDR,
                            timeout=30).json()
        st = (j.get("order") or {}).get("status")
        print(f"  {oid}: {st}", flush=True)
        if st in ("completed", "failed"):
            items = bv.requests.get(f"{bv.BONE}/v1/orders/{oid}/results",
                                    headers=bv.BONE_HDR, timeout=30).json().get("items", [])
            break

    fresh, dead_names = {}, []
    for it in items:
        user = str(it.get("account", "")).split(":", 1)[0]
        if it.get("category") == "success":
            ck = bv.extract_cookie(it.get("results"))
            if ck:
                fresh[user] = ck
    for u in dead:
        if u in fresh:
            with open(HERE / "bypass_result.txt", "a", encoding="utf-8") as f:
                f.write(f"{u}:{creds[u]}:{fresh[u]}" + "\n")
            dead_names.append((u, dead[u]["id"]))
    if not dead_names:
        print("no cookies came back")
        return 1

    api("POST", "/accounts/delete", json={"ids": [i for _, i in dead_names]})
    text = "\n".join(f"{u}:{creds[u]}:{fresh[u]}" for u, _ in dead_names)
    res = api("POST", "/accounts/import", json={"folderId": fid, "text": text})
    print(f"replaced {len(dead_names)}: {res}")
    rental = os.environ.get("ZEROFARM_FILL_RENTAL", "").strip()
    if rental:
        print("fill:", api("POST", f"/rentals/{rental}/fill", json={"folderId": fid}))
    return 0


def cmd_repair(folder_name):
    """Delete accounts flagged issue/error and re-import them with the fresh cookie."""
    fid, fname = ensure_folder(folder_name)
    fresh = {}
    p = HERE / "bypass_result.txt"
    if p.exists():
        for line in p.read_text(encoding="utf-8", errors="replace").splitlines():
            if "_|WARNING:" in line:
                u = line.split(":", 1)[0]
                fresh[u] = line.strip()
    accts = server_accounts()
    bad = [(u, a) for u, a in accts.items() if (a.get("status") in ("issue", "error", "dead", "locked")
                                                and u in fresh)]
    print(f"server accounts: {len(accts)} | flagged and repairable: {len(bad)}")
    if not bad:
        return 0
    ids = [a["id"] for _, a in bad]
    api("POST", "/accounts/delete", json={"ids": ids})
    print(f"deleted {len(ids)} flagged accounts")
    text = "\n".join(fresh[u] for u, _ in bad)
    res = api("POST", "/accounts/import", json={"folderId": fid, "text": text})
    print(f"re-imported from {fname}: {res}")
    rental = os.environ.get("ZEROFARM_FILL_RENTAL", "").strip()
    if rental:
        print("fill:", api("POST", f"/rentals/{rental}/fill", json={"folderId": fid}))
    return 0


def cmd_import(folder_name, direct=False, limit=0, no_fill=False):
    """direct=True: import the SIGNUP cookie straight away, skipping both the rest
    gate and the bypass gate (used to test whether an NL-created cookie survives
    a direct join without being globalized)."""
    state = load_state()
    # v2 (2026-11-23): the folder id is already in the state file -> no GET /folders on every tick (it was ~1 call per
    # 3-5 min).  Only looked up when the state has no id for this folder name.
    known = {k.strip().lower(): (k, v) for k, v in (state.get("folders") or {}).items() if v}
    if folder_name.strip().lower() in known:
        fname, fid = known[folder_name.strip().lower()]
    else:
        fid, fname = ensure_folder(folder_name)
    state.setdefault("folders", {})[fname] = fid
    already = server_users()
    all_rows = read_created()
    fresh = {} if direct else parse_fresh()
    if direct:
        todo = [(u, line) for u, line in all_rows if u not in already]
        if limit:
            todo = todo[-limit:]          # newest first: created.txt is append-only
        print(f"  DIRECT mode: no bypass, no rest — {len(todo)} candidate(s)")
    elif fresh:
        todo = [(u, line) for u, line in all_rows if u not in already and u in fresh]
        print(f"  (waiting for {len([u for u, _ in all_rows if u not in already]) - len(todo)} "
              f"accounts whose bypass has not finished)")
    else:
        todo = [(u, line) for u, line in all_rows if u not in already]

    # stage 2 rest: the cookie was globalized a moment ago; give the account
    # another 20-40 min before ZeroFarm's boxes log in and join a game
    times = {} if direct else load_bypass_times()
    mat = state.setdefault("maturity", {})
    now = time.time()
    ready, resting = [], 0
    for u, line in todo:
        if direct:
            ready.append((u, line))
            continue
        if u not in mat:
            born = times.get(u)
            mat[u] = (born + random.uniform(REST2_MIN, REST2_MAX)) if born else now
        if now >= mat[u]:
            ready.append((u, line))
        else:
            resting += 1
    if resting:
        soonest = min((mat[u] - now) / 60 for u, _ in todo if (u, _) not in ready)
        print(f"  {resting} account(s) resting after bypass (next ready in {soonest:.0f} min)")
    todo = ready
    if not todo:
        save_state(state)
        return 0
    print(f"folder {fname!r} ({fid}) | {len(todo)} missing of {len(all_rows)} local "
          f"(server has {len(already)})")
    if not todo:
        save_state(state)
        return 0
    BATCH = 500
    total = {"imported": 0, "duplicates": 0, "invalid": 0}
    for i in range(0, len(todo), BATCH):
        chunk = todo[i:i + BATCH]
        try:
            res = api("POST", "/accounts/import",
                      json={"folderId": fid, "text": "\n".join(line for _, line in chunk)})
        except SystemExit as e:
            if any(f" {code} " in str(e) for code in ("400", "404")):
                state.get("folders", {}).pop(fname, None)     # stale folder id -> looked up again next tick
                save_state(state)
            raise
        for k in total:
            total[k] += int(res.get(k, 0) or 0)
        for user, _ in chunk:
            state["imported"][user] = {"folder": fid, "at": int(__import__("time").time())}
        _users_cache_add([user for user, _ in chunk])
        print(f"  chunk {i//BATCH + 1}: imported={res.get('imported')} "
              f"duplicates={res.get('duplicates')} invalid={res.get('invalid')}")
    save_state(state)
    print(f"done: {total}")
    rental = "" if no_fill else os.environ.get("ZEROFARM_FILL_RENTAL", "").strip()
    if rental and total["imported"]:
        res = api("POST", f"/rentals/{rental}/fill", json={"folderId": fid})
        print(f"filled rental {rental} from {fname}: {res}")


def cmd_fill(rental_id, folder_name):
    fid, fname = ensure_folder(folder_name, create=False)
    res = api("POST", f"/rentals/{rental_id}/fill", json={"folderId": fid})
    print(f"filled rental {rental_id} from {fname}: {res}")


def main():
    load_env()
    ap = argparse.ArgumentParser()
    ap.add_argument("--list", action="store_true", help="show balance, folders, rentals")
    ap.add_argument("--import", dest="do_import", action="store_true", help="import new accounts")
    ap.add_argument("--folder", default=os.environ.get("ZEROFARM_FOLDER", "Adopt Me"))
    ap.add_argument("--fill", metavar="RENTAL_ID", help="fill a rental's free tabs")
    ap.add_argument("--direct", action="store_true",
                    help="import the signup cookie immediately (no bypass, no rest)")
    ap.add_argument("--no-fill", action="store_true",
                    help="import into the folder only; don't move them onto the rental")
    ap.add_argument("--limit", type=int, default=0,
                    help="with --direct: only the newest N accounts")
    ap.add_argument("--fill-idle", action="store_true",
                    help="move idle book accounts onto the rental so they start farming")
    ap.add_argument("--revive-limit", type=int, default=0,
                    help="max accounts per revive run (cost control)")
    ap.add_argument("--revive", action="store_true",
                    help="dead/401 accounts: get a fresh cookie from bonevn, re-import")
    ap.add_argument("--repair", action="store_true",
                    help="delete issue/error accounts and re-import the fresh cookie")
    args = ap.parse_args()
    if args.list:
        return cmd_list()
    if args.do_import:
        return cmd_import(args.folder, direct=args.direct, limit=args.limit,
                      no_fill=args.no_fill) or 0
    if args.fill:
        return cmd_fill(args.fill, args.folder) or 0
    if args.repair:
        return cmd_repair(args.folder) or 0
    if args.revive:
        return cmd_revive(args.folder, limit=args.revive_limit) or 0
    if args.fill_idle:
        return cmd_fill_idle(args.folder, args.fill) or 0
    ap.print_help()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
