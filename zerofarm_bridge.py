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
import sys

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


def api(method, path, **kwargs):
    headers = {"Authorization": f"Bearer {key()}", "Content-Type": "application/json"}
    r = requests.request(method, BASE + path, headers=headers, timeout=60, **kwargs)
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
    f = HERE / "created.txt"
    if not f.exists():
        return []
    out = []
    for line in f.read_text(encoding="utf-8", errors="replace").splitlines():
        line = line.strip()
        if "_|WARNING:" not in line:
            continue
        parts = line.split(":", 2)
        if len(parts) < 3:
            continue
        user, pwd, cookie = parts[0], parts[1], parts[2]
        cookie = cookie.split("_|WARNING:", 1)[0] + "_|WARNING:" + cookie.split("_|WARNING:", 1)[1]
        out.append((user, f"{user}:{pwd}:{cookie}"))
    return out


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


def cmd_import(folder_name):
    state = load_state()
    fid, fname = ensure_folder(folder_name)
    state["folders"][fname] = fid
    todo = [(u, line) for u, line in read_created() if u not in state["imported"]]
    print(f"folder {fname!r} ({fid}) | {len(todo)} new of {len(read_created())} accounts")
    if not todo:
        save_state(state)
        return 0
    BATCH = 500
    total = {"imported": 0, "duplicates": 0, "invalid": 0}
    for i in range(0, len(todo), BATCH):
        chunk = todo[i:i + BATCH]
        res = api("POST", "/accounts/import",
                  json={"folderId": fid, "text": "\n".join(line for _, line in chunk)})
        for k in total:
            total[k] += int(res.get(k, 0) or 0)
        for user, _ in chunk:
            state["imported"][user] = {"folder": fid, "at": int(__import__("time").time())}
        print(f"  chunk {i//BATCH + 1}: imported={res.get('imported')} "
              f"duplicates={res.get('duplicates')} invalid={res.get('invalid')}")
    save_state(state)
    print(f"done: {total}")
    rental = os.environ.get("ZEROFARM_FILL_RENTAL", "").strip()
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
    args = ap.parse_args()
    if args.list:
        return cmd_list()
    if args.do_import:
        return cmd_import(args.folder) or 0
    if args.fill:
        return cmd_fill(args.fill, args.folder) or 0
    ap.print_help()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
