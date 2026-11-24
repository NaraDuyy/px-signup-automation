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
    print(r.status_code, r.text[:220])
    oid = r.json().get("order_id")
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
                        # NOT go to the farm directly: globalize it again (NL)
                        # and import only if that second bypass succeeds.
                        have = accounts_with_cookies()
                        pwd = (have.get(user) or {}).get("password") or ""
                        region = os.environ.get("BYPASS_REGION", "NL")
                        if not pwd:
                            st["accounts"][user].update(
                                {"status": "dead_final", "result": "no_password"})
                            print(f"  no password for {user}; cannot globalize")
                        else:
                            r2 = bridge.requests.post(
                                f"{bridge.BONE}/v1/orders",
                                headers={**bridge.BONE_HDR,
                                         "Idempotency-Key": str(uuid.uuid4())},
                                json={"service": "bypasscookie",
                                      "accounts": [f"{user}:{pwd}:{ck}"],
                                      "options": {"region": region}},
                                timeout=60)
                            oid2 = None
                            try:
                                oid2 = r2.json().get("order_id")
                            except Exception:
                                pass
                            if oid2:
                                st["orders"].append(
                                    {"order_id": oid2, "service": "bypasscookie",
                                     "users": [user], "region": region,
                                     "round": 2,
                                     "submitted": time.strftime("%Y-%m-%dT%H:%M:%S"),
                                     "status": "pending"})
                                st["accounts"][user].update(
                                    {"status": "queued_bypass2",
                                     "cookie2": ck, "order_id2": oid2})
                                print(f"  revived {user}: queued second globalize {oid2}")
                            else:
                                st["accounts"][user].update(
                                    {"status": "dead_final",
                                     "result": "bypass2_submit_failed"})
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
                    st["accounts"][user].update({"status": "dead_final",
                                                 "result": it.get("result_type")})
                    print(f"  dead (bypass round 2): {user} ({it.get('result_type')})")
                    if it.get("result_type") == "banned_faceid":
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
                    # standing rule: banned_faceid -> block + delete wherever it lives
                    if it.get("result_type") == "banned_faceid":
                        try:
                            import faceid_guard
                            msg = faceid_guard.handle(user, it.get("result_type"), bridge)
                            if msg:
                                print("  " + msg)
                        except Exception as e:
                            print(f"  faceid_guard failed: {type(e).__name__}")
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
            pairs = [f"{u}:{have[u]['password']}" for u in dead if u in have]
            if pairs:
                print(f"\nfallback getcookie for {len(pairs)} dead account(s)")
                ik = str(uuid.uuid4())
                r = bridge.requests.post(
                    f"{bridge.BONE}/v1/orders",
                    headers={**bridge.BONE_HDR, "Idempotency-Key": ik},
                    json={"service": "getcookie", "accounts": pairs}, timeout=60)
                print(r.status_code, r.text[:180])
                oid = None
                try:
                    oid = r.json().get("order_id")
                except Exception:
                    pass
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
