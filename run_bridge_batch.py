"""BRIDGE pipeline only — bonevn bypass (region-aware) -> Farmsync, decoupled.

The signup pipeline (run_signup_batch.py) never waits for this. Accounts are
queued from created.txt, one bonevn order is submitted per batch, and orders
are drained when they settle (the bypass queue can be hundreds deep).

Usage (through the `terminal` tool):
  py -3 -u run_bridge_batch.py --submit --region US   # queue what's new
  py -3 -u run_bridge_batch.py --poll                 # drain settled orders
  py -3 -u run_bridge_batch.py --status               # state summary
Repeat --poll freely; state lives in bridge_state.json and is resumable.
"""

import argparse
import json
import os
import random
import pathlib
import re
import sys
import time
import uuid

HERE = pathlib.Path(__file__).parent
STATE = HERE / "bridge_state.json"

import bonevn_to_farmsync as bridge


def load_state():
    if STATE.exists():
        return json.loads(STATE.read_text(encoding="utf-8"))
    return {"orders": [], "accounts": {}}


def save_state(st):
    STATE.write_text(json.dumps(st, indent=1), encoding="utf-8")


def accounts_with_cookies():
    out = {}
    for line in (HERE / "created.txt").read_text(encoding="utf-8").splitlines():
        parsed = bridge.parse_account_line(line)
        if not parsed:
            continue
        user, pwd, cookie = parsed
        out[user] = {"password": pwd, "cookie": cookie}
    return out


REST_MIN, REST_MAX = 0, 0      # no rest: create -> globalize -> push immediately
# The user asked to drop the hold entirely ("doesnt need to rest, skip the rest
# process now"). It was added to avoid the classic new-account+instant-join
# trigger, but with the globalize step in front of BOTH destinations the hold is
# no longer wanted. Re-enable with REST_MIN/REST_MAX in seconds if needed.


def created_times():
    p = HERE / "created_at.jsonl"
    out = {}
    if p.exists():
        for line in p.read_text(encoding="utf-8", errors="replace").splitlines():
            try:
                d = json.loads(line)
                out[d["user"]] = float(d["ts"])
            except Exception:
                continue
    return out


def cmd_submit(args):
    st = load_state()
    have = accounts_with_cookies()
    pending = [u for u in have if u not in st["accounts"]]
    if not pending:
        print("nothing new to submit")
        return 0

    # Rest gate: signing up, globalizing and joining from different IPs within
    # minutes is what triggers Roblox's face lock. Each account gets a random
    # 30-60 minute hold before its first login (the bypass).
    times = created_times()
    mat = st.setdefault("maturity", {})
    now = time.time()
    ready, resting = [], 0
    for u in pending:
        if u not in mat:
            born = times.get(u)
            mat[u] = (born + random.uniform(REST_MIN, REST_MAX)) if born else now
        if now >= mat[u]:
            ready.append(u)
        else:
            resting += 1
    if resting:
        soonest = min((mat[u] - now) / 60 for u in pending if u not in ready)
        print(f"{resting} account(s) still resting (next ready in {soonest:.0f} min)")
    pending = ready
    if not pending:
        return 0
    lines = [f"{u}:{have[u]['password']}:{have[u]['cookie']}" for u in pending]
    print(f"submitting bypasscookie for {len(lines)} account(s), region {args.region}")
    ik = str(uuid.uuid4())
    r = bridge.requests.post(
        f"{bridge.BONE}/v1/orders",
        headers={**bridge.BONE_HDR, "Idempotency-Key": ik},
        json={"service": "bypasscookie", "accounts": lines,
              "options": {"region": args.region}}, timeout=60)
    try:
        oid = r.json().get("order_id")
    except Exception:
        oid = None
    print(r.status_code, f"order_id={oid}")   # never print the body: errors can echo input lines
    if not oid:
        return 1
    st["orders"].append({"order_id": oid, "service": "bypasscookie",
                         "users": pending, "region": args.region,
                         "submitted": time.strftime("%Y-%m-%dT%H:%M:%S"),
                         "status": "pending"})
    for u in pending:
        st["accounts"][u] = {"status": "queued", "order_id": oid}
    save_state(st)
    print(f"queued order {oid} for {len(pending)} account(s)")
    return 0


def import_success(st, user, cookie):
    pwd = accounts_with_cookies().get(user, {}).get("password", "")
    # ALWAYS record the refreshed cookie first — ZeroFarm imports from this file
    with open(HERE / "bypass_result.txt", "a", encoding="utf-8") as f:
        f.write(f"{user}:{pwd}:{cookie}\n")   # raw cookie, no prefix
    # record WHEN the cookie was globalized: ZeroFarm waits again before import
    with open(HERE / "bypass_at.jsonl", "a", encoding="utf-8") as f:
        f.write(json.dumps({"user": user, "ts": time.time()}) + "\n")
    if os.environ.get("FARMSYNC_SYNC", "0") == "1":
        folder = bridge.resolve_folder("original")
        status, info = bridge.fs_create({"username": user, "password": pwd,
                                         "cookie": cookie}, folder)
        st["accounts"][user].update({"status": "done", "farmsync": status,
                                     "cookie_saved": True})
        print(f"  farmsync {status}: {user} {str(info)[:70]}")
    else:
        st["accounts"][user].update({"status": "done", "cookie_saved": True})
        print(f"  bypass ok: {user} (farmsync skipped)")


LINE_USER = re.compile(r"^[A-Za-z0-9_]{3,20}$")
_LAST_SUBMIT = [0.0]


def _line_ok(user, pwd, cookie=None):
    """bonevn rejects the WHOLE order (422) when one line is malformed."""
    if not (LINE_USER.match(user or "") and pwd and not re.search(r"[:\s]", pwd)):
        return False
    if cookie is not None and not (cookie.startswith("_|WARNING:") and not re.search(r"\s", cookie)):
        return False
    return True


def _pace():
    """bonevn allows 1 submit per 5 s per API key (shared by every host and session)."""
    wait = 6.0 - (time.time() - _LAST_SUBMIT[0])
    if wait > 0:
        time.sleep(wait)
    _LAST_SUBMIT[0] = time.time()


def import_unglobalized(st, user, cookie, why):
    """The user wants EVERY getcookie result to reach ZeroFarm, also when the second NL
    globalize failed or was rejected. The importer feeds from bypass_result.txt, so the line
    goes there; the username is also listed in unglobalized.txt so these accounts stay
    distinguishable from globalized ones. No bypass_at entry (it was not globalized)."""
    pwd = accounts_with_cookies().get(user, {}).get("password", "")
    if not _line_ok(user, pwd, cookie):
        st["accounts"][user].update({"status": "dead_final", "result": "bad_line"})
        print(f"  {user}: line not importable (bad_line)")
        return False
    with open(HERE / "bypass_result.txt", "a", encoding="utf-8") as f:
        f.write(f"{user}:{pwd}:{cookie}\n")
    with open(HERE / "unglobalized.txt", "a", encoding="utf-8") as f:
        f.write(user + "\n")
    st["accounts"][user].update({"status": "done", "cookie_saved": True,
                                 "unglobalized": True, "unglobalized_why": str(why)})
    print(f"  {user}: second globalize {why}; imported with the getcookie cookie")
    return True


def submit_round2(st):
    """ONE batched second NL globalize for every account parked in 'getcookie_ok'.

    The getcookie cookie is not region-matched, so it is globalized again and only
    that result is imported. Rate-limit/5xx/timeouts keep the accounts parked and the
    next poll retries with the SAME Idempotency-Key and body (a new key after a 5xx
    can mean a duplicate paid order). Order bodies are never printed.
    """
    parked = [u for u, a in st["accounts"].items()
              if a.get("status") == "getcookie_ok" and a.get("cookie2")]
    if not parked:
        return
    have = accounts_with_cookies()
    region = os.environ.get("BYPASS_REGION", "NL")
    lines, users = [], []
    for u in parked:
        pwd = (have.get(u) or {}).get("password") or ""
        ck = st["accounts"][u]["cookie2"]
        if not _line_ok(u, pwd, ck):
            st["accounts"][u].update({"status": "dead_final", "result": "bad_line"})
            print(f"  bad line for {u}; not sent")
            continue
        lines.append(f"{u}:{pwd}:{ck}")
        users.append(u)
        if len(users) >= 60:
            break
    if not users:
        save_state(st)
        return
    pend = st.get("bypass2_pending") or {}
    key = pend.get("key") if pend.get("users") == sorted(users) else None
    if not key:
        key = str(uuid.uuid4())
        st["bypass2_pending"] = {"key": key, "users": sorted(users)}
        save_state(st)                  # key + user set persisted BEFORE sending
    _pace()
    try:
        r = bridge.requests.post(
            f"{bridge.BONE}/v1/orders",
            headers={**bridge.BONE_HDR, "Idempotency-Key": key},
            json={"service": "bypasscookie", "accounts": lines,
                  "options": {"region": region}}, timeout=60)
    except Exception as e:
        print(f"second globalize: submit failed ({type(e).__name__}); {len(users)} parked, retry next poll")
        return
    oid2 = None
    try:
        oid2 = r.json().get("order_id")
    except Exception:
        pass
    print(f"second globalize: HTTP {r.status_code} order_id={oid2} for {len(users)} account(s)")
    if oid2 and r.status_code < 300:
        st["orders"].append({"order_id": oid2, "service": "bypasscookie",
                             "users": users, "region": region, "round": 2,
                             "submitted": time.strftime("%Y-%m-%dT%H:%M:%S"),
                             "status": "pending"})
        for u in users:
            st["accounts"][u].update({"status": "queued_bypass2", "order_id2": oid2})
        st.pop("bypass2_pending", None)
        save_state(st)
        print(f"queued second globalize order {oid2} for {len(users)}")
    elif r.status_code in (409, 429) or r.status_code >= 500:
        print("  rate-limited/busy: accounts stay parked, retry next poll with the same key")
    else:
        for u in users:
            a = st["accounts"][u]
            a["bypass2_tries"] = a.get("bypass2_tries", 0) + 1
            if a["bypass2_tries"] >= 3:
                if not import_unglobalized(st, u, a.get("cookie2", ""), f"bypass2_http_{r.status_code}"):
                    a.update({"status": "dead_final", "result": f"bypass2_http_{r.status_code}"})
        st.pop("bypass2_pending", None)
        save_state(st)
        print(f"  not accepted (HTTP {r.status_code}); try {st['accounts'][users[0]].get('bypass2_tries')} of 3")


def cmd_poll(args):
    st = load_state()
    active = [o for o in st["orders"] if o.get("status") not in ("completed", "failed")]
    if not active:
        print("no active orders")
    for o in active:
        oid = o["order_id"]
        j = bridge.requests.get(f"{bridge.BONE}/v1/orders/{oid}",
                                headers=bridge.BONE_HDR, timeout=30).json()
        order = j.get("order", {})
        stt = order.get("status")
        print(f"{oid}: {stt} success={order.get('success')} "
              f"failed={order.get('failed')} processed={order.get('processed')}/{order.get('total')}")
        if stt not in ("completed", "failed"):
            continue
        o["status"] = stt
        items = bridge.requests.get(f"{bridge.BONE}/v1/orders/{oid}/results",
                                    headers=bridge.BONE_HDR,
                                    timeout=30).json().get("items", [])
        for it in items:
            user = str(it.get("account", "")).split(":", 1)[0]
            if user not in st["accounts"]:
                continue
            if it.get("category") == "success":
                ck = bridge.extract_cookie(it.get("results"))
                if ck:
                    if o.get("service") == "getcookie":
                        # A getcookie cookie is not region-matched, so it does
                        # NOT go to the farm directly: park it; ONE batched second
                        # NL globalize is submitted after this loop.
                        have = accounts_with_cookies()
                        pwd = (have.get(user) or {}).get("password") or ""
                        if not pwd:
                            st["accounts"][user].update(
                                {"status": "dead_final", "result": "no_password"})
                            print(f"  no password for {user}; cannot globalize")
                        else:
                            st["accounts"][user].update(
                                {"status": "getcookie_ok", "cookie2": ck})
                            print(f"  getcookie ok: {user} (second globalize pending)")
                    else:
                        st["accounts"][user].update({"status": "bypassed",
                                                     "cookie": ck})
                        import_success(st, user, ck)
            else:
                if o.get("service") == "getcookie":
                    st["accounts"][user].update({"status": "dead_final",
                                                 "result": it.get("result_type")})
                    print(f"  dead (getcookie): {user}")
                elif o.get("round") == 2:
                    rt = it.get("result_type")
                    ck2 = (st["accounts"][user].get("cookie2") or "")
                    if ck2 and import_unglobalized(st, user, ck2, f"failed:{rt}"):
                        pass
                    else:
                        st["accounts"][user].update({"status": "dead_final", "result": rt})
                        print(f"  dead (bypass round 2): {user} ({rt})")
                    if False:      # round 2: face-locked accounts are imported too; another pipeline deletes them in ZeroFarm
                        try:
                            import faceid_guard
                            msg = faceid_guard.handle(user, it.get("result_type"), bridge)
                            if msg:
                                print("  " + msg)
                        except Exception as e:
                            print(f"  faceid_guard failed: {type(e).__name__}")
                else:
                    st["accounts"][user].update({"status": "dead",
                                                 "result": it.get("result_type")})
                    print(f"  dead (bypass): {user} ({it.get('result_type')})")
                    # user 02:2x: face-locked accounts now go to ZeroFarm too (another pipeline deletes them
                    # there for management). faceid_guard (block lists + delete) is NOT run for them any more.
                    if it.get("result_type") == "banned_faceid":
                        sc = (accounts_with_cookies().get(user) or {}).get("cookie", "")
                        if not import_unglobalized(st, user, sc, "faceid_round1"):
                            st["accounts"][user].update({"status": "dead_final", "result": "banned_faceid"})
        save_state(st)

    # fallback: mint fresh cookies for bypass-dead accounts via getcookie
    # OFF by default — bonevn getcookie is 150₫ per account; the user asked for
    # it to stay disabled. BONEVN_GETCOOKIE=1 re-enables it.
    if args.fallback_getcookie and os.environ.get("BONEVN_GETCOOKIE", "0") == "1":
        dead = [u for u, a in st["accounts"].items()
                if a.get("status") == "dead"
                and not a.get("getcookie_tried")
                and a.get("result") != "banned_faceid"]
        if dead:
            have = accounts_with_cookies()
            pairs = [f"{u}:{have[u]['password']}" for u in dead
                     if u in have and _line_ok(u, have[u]['password'])]
            if pairs:
                print(f"\nfallback getcookie for {len(pairs)} dead account(s)")
                ik = str(uuid.uuid4())
                _pace()
                r = bridge.requests.post(
                    f"{bridge.BONE}/v1/orders",
                    headers={**bridge.BONE_HDR, "Idempotency-Key": ik},
                    json={"service": "getcookie", "accounts": pairs}, timeout=60)
                oid = None
                try:
                    oid = r.json().get("order_id")
                except Exception:
                    pass
                print(r.status_code, f"order_id={oid}")   # never print the body
                if oid:
                    st["orders"].append({"order_id": oid, "service": "getcookie",
                                         "users": [p.split(":")[0] for p in pairs],
                                         "region": "-",
                                         "submitted": time.strftime("%Y-%m-%dT%H:%M:%S"),
                                         "status": "pending"})
                    for p in pairs:
                        u = p.split(":")[0]
                        st["accounts"][u].update({"status": "queued_getcookie",
                                                  "getcookie_tried": True,
                                                  "order_id": oid})
                    save_state(st)
                    print(f"queued getcookie order {oid} for {len(pairs)}")
    submit_round2(st)
    return 0


def cmd_status(args):
    st = load_state()
    counts = {}
    for u, a in st["accounts"].items():
        counts[a.get("status")] = counts.get(a.get("status"), 0) + 1
    print("orders:")
    for o in st["orders"]:
        print(f"  {o['order_id']} [{o.get('service','bypasscookie')}] "
              f"{o['status']} users={len(o['users'])} region={o.get('region')}")
    print("accounts:", dict(counts))
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--submit", action="store_true")
    ap.add_argument("--poll", action="store_true")
    ap.add_argument("--status", action="store_true")
    ap.add_argument("--region", default=os.environ.get("BYPASS_REGION", "NL"))
    ap.add_argument("--fallback-getcookie", action="store_true",
                    help="for bypass rows that came back dead, mint via getcookie")
    args = ap.parse_args()
    if args.submit:
        return cmd_submit(args)
    if args.poll:
        return cmd_poll(args)
    return cmd_status(args)


if __name__ == "__main__":
    sys.exit(main())
