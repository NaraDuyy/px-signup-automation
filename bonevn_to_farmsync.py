"""bonevn -> Farmsync bridge (working, verified).

Pipeline:
  1. bonevn bypasscookie (region-aware)   -> fresh global .ROBLOSECURITY
  2. fallback: bonevn getcookie           -> for rows bypass reported dead
  3. Farmsync: create each account into the target folder's ORIGINAL child
     (from_child_folder_id), or COMPLETED child with --folder-target completed
     - already-exists -> PUT update pushes the fresh cookie
  4. verify: list accounts + folder counts

Usage (through the `terminal` tool):
  py -3 -u bonevn_to_farmsync.py --dry-run
  py -3 -u bonevn_to_farmsync.py --region auto
  py -3 -u bonevn_to_farmsync.py --region VN --fallback-getcookie
  py -3 -u bonevn_to_farmsync.py --folder-target completed

Notes measured live:
  - bypasscookie returns the FULL line 'user:pass:<cookie>'; cookie from '_|WARNING:'.
  - POST /api/self/accounts/bulk returns 405 on the deployed API; use single create.
  - account.folder_id must be the folder's Original/Completed CHILD id, not the
    folder's own id ('folder_id must be the folder's Original or Completed
    Folder ID').
"""

import argparse
import json
import pathlib
import sys
import time
import uuid

import requests

HERE = pathlib.Path(__file__).parent
ENV = {}
for line in (HERE / ".env").read_text(encoding="utf-8").splitlines():
    line = line.strip()
    if line and not line.startswith("#") and "=" in line:
        k, _, v = line.partition("=")
        ENV[k.strip()] = v.strip()

BONE = ENV.get("BONEVN_BASE_URL", "https://api.bonevn.net")
BONE_HDR = {"X-API-Key": ENV["BONEVN_API_KEY"], "Content-Type": "application/json"}
FS = ENV.get("FARMSYNC_BASE_URL", "https://api.farmsync.cloud")
FS_HDR = {"Authorization": f"Bearer {ENV['FARMSYNC_TOKEN']}",
          "Content-Type": "application/json"}
FOLDER_ID = ENV.get("FARMSYNC_FOLDER_ID", "")


def mask(c):
    c = str(c or "")
    return f"len={len(c)} {c[:14]!r}...{c[-6:]!r}" if len(c) > 24 else "<short>"


def extract_cookie(s):
    i = str(s or "").find("_|WARNING:")
    return str(s)[i:] if i >= 0 else None


def parse_account_line(line):
    """user:pass:<raw cookie>  (also accepts legacy .ROBLOSECURITY= form)."""
    line = line.strip()
    if ".ROBLOSECURITY=" in line:
        head, _, cookie = line.partition(".ROBLOSECURITY=")
        head = head.rstrip(":")
        if ":" in head:
            user, pwd = head.split(":", 1)
            return user, pwd, cookie
        return None
    parts = line.split(":", 2)
    if len(parts) == 3 and parts[2].startswith("_|WARNING:"):
        return parts[0], parts[1], parts[2]
    return None


def load_accounts():
    out = []
    for line in (HERE / "created.txt").read_text(encoding="utf-8").splitlines():
        parsed = parse_account_line(line)
        if not parsed:
            continue
        user, pwd, cookie = parsed
        out.append({"username": user, "password": pwd, "cookie": cookie})
    br = HERE / "bypass_result.txt"
    if br.exists():
        for line in br.read_text(encoding="utf-8").splitlines():
            parsed = parse_account_line(line)
            if parsed:
                u, _, cookie = parsed
                for a in out:
                    if a["username"] == u:
                        a["cookie"] = cookie
    return out


def bone_order(service, accounts, options=None, timeout_s=300):
    ik = str(uuid.uuid4())
    body = {"service": service, "accounts": accounts}
    if options:
        body["options"] = options
    r = requests.post(f"{BONE}/v1/orders",
                      headers={**BONE_HDR, "Idempotency-Key": ik},
                      json=body, timeout=60)
    print(f"[{service}] submit {r.status_code}: {r.text[:180]}")
    try:
        oid = r.json().get("order_id")
    except Exception:
        return None, []
    if not oid:
        return None, []
    for _ in range(timeout_s // 3):
        time.sleep(3)
        o = requests.get(f"{BONE}/v1/orders/{oid}", headers=BONE_HDR,
                         timeout=30).json().get("order", {})
        if o.get("status") in ("completed", "failed"):
            print(f"[{service}] {oid}: {o.get('status')} "
                  f"success={o.get('success')} failed={o.get('failed')}")
            break
    items = requests.get(f"{BONE}/v1/orders/{oid}/results",
                         headers=BONE_HDR, timeout=30).json().get("items", [])
    return oid, items


def resolve_folder(target="original"):
    folders = requests.get(f"{FS}/api/self/folders", headers=FS_HDR,
                           timeout=30).json()
    f = next((x for x in folders if x.get("id") == FOLDER_ID), None)
    if not f:
        raise SystemExit(f"folder {mask(FOLDER_ID)} not found in /api/self/folders")
    key = "from_child_folder_id" if target == "original" else "to_child_folder_id"
    cid = f.get(key)
    if not cid:
        raise SystemExit(f"folder has no {key}")
    print(f"folder: {f.get('folder_name')!r} -> {target} child {cid[:16]}...")
    return cid


def fs_create(acct, folder_id):
    body = {"username": acct["username"], "password": acct["password"],
            "cookie": acct["cookie"], "folder_id": folder_id, "unassigned": False}
    r = requests.post(f"{FS}/api/self/accounts", headers=FS_HDR, json=body,
                      timeout=60)
    if r.status_code == 200:
        return "created", r.text[:120]
    if r.status_code == 400 and "already exists" in r.text.lower():
        u = acct["username"]
        r2 = requests.put(f"{FS}/api/self/accounts/{u}", headers=FS_HDR,
                          json={"cookie": acct["cookie"], "folder_id": folder_id},
                          timeout=60)
        return ("updated" if r2.status_code == 200 else "update_failed",
                f"{r2.status_code} {r2.text[:120]}")
    return "failed", f"{r.status_code} {r.text[:160]}"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--region", default="auto")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--fallback-getcookie", action="store_true")
    ap.add_argument("--folder-target", choices=["original", "completed"],
                    default="original")
    ap.add_argument("--limit", type=int, default=0)
    args = ap.parse_args()

    accounts = load_accounts()
    if args.limit:
        accounts = accounts[: args.limit]
    print(f"accounts: {len(accounts)} -> {[a['username'] for a in accounts]}")
    print(f"region: {args.region}   folder_id: {mask(FOLDER_ID)}")

    lines = [f"{a['username']}:{a['password']}:{a['cookie']}" for a in accounts]
    if args.dry_run:
        r = requests.post(f"{BONE}/v1/orders/validate", headers=BONE_HDR,
                          json={"service": "bypasscookie", "accounts": lines,
                                "options": {"region": args.region}}, timeout=30)
        print("validate:", r.status_code, r.text[:300])
        resolve_folder(args.folder_target)
        return 0

    _, items = bone_order("bypasscookie", lines, {"region": args.region})
    fresh, dead = {}, []
    for it in items:
        user = str(it.get("account", "")).split(":", 1)[0]
        if it.get("category") == "success":
            ck = extract_cookie(it.get("results"))
            if ck:
                fresh[user] = ck
                print(f"  OK   {user}: fresh cookie {mask(ck)}")
        else:
            dead.append(user)
            print(f"  DEAD {user}: {it.get('result_type')} "
                  f"billable={it.get('billable')}")

    if dead and args.fallback_getcookie:
        print(f"\nfallback getcookie for {dead}")
        pairs = [f"{u}:{next(a['password'] for a in accounts if a['username'] == u)}"
                 for u in dead]
        _, items2 = bone_order("getcookie", pairs)
        for it in items2:
            user = str(it.get("account", "")).split(":", 1)[0]
            if it.get("category") == "success":
                ck = extract_cookie(it.get("results"))
                if ck:
                    fresh[user] = ck
                    print(f"  OK   {user}: getcookie minted {mask(ck)}")

    if not fresh:
        print("\nnothing to import")
        return 1

    # persist the fresh cookies immediately (rotation kills stale copies)
    with open(HERE / "bypass_result.txt", "w", encoding="utf-8") as f:
        for u, ck in fresh.items():
            pwd = next(a["password"] for a in accounts if a["username"] == u)
            f.write(f"{u}:{pwd}:{ck}\n")   # raw cookie, no prefix
    print(f"saved {len(fresh)} cookie(s) to bypass_result.txt")

    folder_id = resolve_folder(args.folder_target)
    print(f"\nFarmsync import: {len(fresh)} account(s)")
    results = {}
    for u, ck in fresh.items():
        acct = {"username": u,
                "password": next(a["password"] for a in accounts
                                 if a["username"] == u),
                "cookie": ck}
        status, info = fs_create(acct, folder_id)
        results[u] = status
        print(f"  {status:14} {u}: {info}")

    time.sleep(1)
    r = requests.get(f"{FS}/api/self/accounts", headers=FS_HDR, timeout=60)
    if r.status_code == 200:
        mine = {a.get("username"): a for a in r.json()}
        for u in fresh:
            a = mine.get(u)
            print(f"  verify {u}: present={bool(a)} "
                  f"folder_match={bool(a) and a.get('folder_id') == folder_id} "
                  f"dead_cookie={a.get('dead_cookie') if a else '-'}")
    f2 = requests.get(f"{FS}/api/self/folders", headers=FS_HDR, timeout=30).json()
    t2 = next((x for x in f2 if x.get("id") == FOLDER_ID), {})
    print(f"folder counts: from={t2.get('total_accounts_from')} "
          f"to={t2.get('total_accounts_to')}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
