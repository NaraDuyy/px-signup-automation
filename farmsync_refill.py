"""Keep a Farmsync folder topped up BEFORE accounts go to ZeroFarm.

The pipeline now has an order: park accounts in the Farmsync folder
"Adopt Me - Receiver" until it holds CAP accounts, and only send the surplus to
ZeroFarm. Accounts parked here are recorded in farmsync_hold.txt, and
zerofarm_bridge skips that list so nothing lands in both panels.

    python farmsync_refill.py --cap 100            # refill from created.txt
    python farmsync_refill.py --cap 100 --dry-run
    python farmsync_refill.py --status             # counts only, no writes
"""
import argparse
import json
import os
import pathlib
import sys

import requests

HERE = pathlib.Path(__file__).resolve().parent
HOLD = HERE / "farmsync_hold.txt"
CREATED = HERE / "created.txt"
TARGET = "acc13efb8662e1a9cba8fb180aa936024e9016e2ad3717ad07e4782a74a326ca"


def load_env():
    p = HERE / ".env"
    if not p.exists():
        return
    for line in p.read_text(encoding="utf-8", errors="replace").splitlines():
        line = line.strip()
        if line and not line.startswith("#") and "=" in line:
            k, _, v = line.partition("=")
            os.environ.setdefault(k.strip(), v.strip())


def base():
    return os.environ.get("FARMSYNC_BASE_URL", "").rstrip("/")


def headers():
    return {"Authorization": "Bearer " + os.environ.get("FARMSYNC_TOKEN", ""),
            "accept": "application/json"}


def folders():
    r = requests.get(base() + "/api/self/folders", headers=headers(), timeout=40)
    r.raise_for_status()
    d = r.json()
    return d if isinstance(d, list) else (d.get("folders") or [])


def folder_counts(folder_id):
    for f in folders():
        if f.get("id") == folder_id:
            return f
    return None


def held():
    if not HOLD.exists():
        return set()
    return {l.split(":", 1)[0].strip() for l in HOLD.read_text(encoding="utf-8").splitlines() if l.strip()}


def blocked():
    p = HERE / "farmsync_block.txt"
    if not p.exists():
        return set()
    return {l.strip() for l in p.read_text(encoding="utf-8").splitlines() if l.strip()}


def reconcile_deletions():
    """Anything we pushed that is gone from the panel was deleted by hand.

    Without this the refill treats a manual delete as missing stock and pushes
    the same usernames back on the next tick (the "why does this account keep
    coming back" bug). Deletions become permanent via farmsync_block.txt.
    """
    parked = held()
    if not parked:
        return 0
    live = set()
    try:
        r = requests.get(base() + "/api/self/accounts", headers=headers(), timeout=60)
        rows = r.json()
        rows = rows if isinstance(rows, list) else (rows.get("accounts") or [])
        live = {a.get("username") for a in rows if a.get("username")}
    except Exception as e:
        print(f"reconcile skipped ({type(e).__name__})")
        return 0
    gone = parked - live
    if not gone:
        return 0
    with open(HERE / "farmsync_block.txt", "a", encoding="utf-8") as fh:
        for u in sorted(gone):
            fh.write(u + "\n")
    keep = parked - gone
    HOLD.write_text("\n".join(sorted(keep)) + ("\n" if keep else ""), encoding="utf-8")
    print(f"reconcile: {len(gone)} deleted by hand -> blocked from refill")
    return len(gone)


def accounts():
    """Accounts eligible for the receiver, freshest cookie first.

    With FARMSYNC_REQUIRE_BYPASS=1 (default) only accounts whose bonevn NL
    globalize has settled are returned — pushing a raw signup cookie produces a
    receiver whose first farm login triggers FACEVERIFICATION within minutes.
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
                rows[parts[0]] = {"username": parts[0], "password": parts[1],
                                  "cookie": parts[2]}
        return rows

    signup = parse("created.txt")
    bypass = parse("bypass_result.txt")

    if os.environ.get("FARMSYNC_REQUIRE_BYPASS", "1") == "1":
        # only globalized accounts, in creation order
        pool = [bypass[u] for u in signup if u in bypass]
    else:
        pool = []
        for u, a in signup.items():
            pool.append(bypass.get(u) or a)
    return pool


def fs_create(acct, folder_id):
    body = {"username": acct["username"], "password": acct["password"],
            "cookie": acct["cookie"], "folder_id": folder_id, "unassigned": False}
    r = requests.post(base() + "/api/self/accounts", headers=headers(), json=body, timeout=60)
    if r.status_code in (200, 201):
        return "created"
    if r.status_code == 400 and "already exists" in r.text.lower():
        u = acct["username"]
        r2 = requests.put(f"{base()}/api/self/accounts/{u}", headers=headers(),
                          json={"cookie": acct["cookie"], "folder_id": folder_id}, timeout=60)
        return "updated" if r2.status_code in (200, 204) else f"update_failed:{r2.status_code}"
    return f"failed:{r.status_code}:{r.text[:80]}"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--folder", default=os.environ.get("FARMSYNC_REFILL_FOLDER", TARGET))
    ap.add_argument("--cap", type=int, default=int(os.environ.get("FARMSYNC_REFILL_CAP", "100")))
    ap.add_argument("--child", choices=["original", "completed"], default="original",
                    help="original = from_child (fresh), completed = to_child")
    ap.add_argument("--status", action="store_true")
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()

    load_env()
    if not base() or not os.environ.get("FARMSYNC_TOKEN"):
        print("farmsync credentials missing in .env")
        return 0

    if os.environ.get("FARMSYNC_REFILL") == "0":
        print("refill disabled (FARMSYNC_REFILL=0)")
        return 0

    f = folder_counts(args.folder)
    if not f:
        print(f"folder {args.folder[:12]}… not found")
        return 0

    # learn manual deletions BEFORE measuring room, so a delete is not stock
    reconcile_deletions()

    key = "from_child_folder_id" if args.child == "original" else "to_child_folder_id"
    count_key = "total_accounts_from" if args.child == "original" else "total_accounts_to"
    have = int(f.get(count_key) or 0)
    room = max(0, args.cap - have)
    name = f.get("folder_name") or "(unnamed)"
    print(f"farmsync {name!r}: {have}/{args.cap} in {args.child} child, room {room}")
    if args.status or room == 0:
        return 0

    child = f.get(key)
    already = held() | blocked()
    pool = [a for a in reversed(accounts()) if a["username"] not in already][:room]
    if not pool:
        print("no unparked accounts to push")
        return 0
    if args.dry_run:
        print(f"would push {len(pool)} (dry run): {[a['username'] for a in pool[:5]]}…")
        return 0

    ok = 0
    with open(HOLD, "a", encoding="utf-8") as fh:
        for a in pool:
            # Re-read the folder before EVERY push: eleven hosts run this at
            # once, and a start-of-run count let a deploy overshoot 423/100.
            fresh = folder_counts(args.folder)
            have = int((fresh or {}).get(count_key) or 0)
            if have >= args.cap:
                print(f"folder reached {have}/{args.cap} — stopping")
                break
            res = fs_create(a, child)
            if res in ("created", "updated"):
                ok += 1
                fh.write(f"{a['username']}\n")
                fh.flush()
            else:
                print(f"  {a['username']}: {res}")
    print(f"pushed {ok}/{len(pool)} into farmsync {args.child}; {args.cap - have - ok} still needed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
