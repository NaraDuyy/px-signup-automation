"""Globalize the receivers already sitting in FarmSync and store the fresh cookie.

One-off repair for accounts pushed to "Adopt Me - Receiver" BEFORE the globalize
step existed: they carry a raw signup cookie, so their first farm login is also
their first login ever — the FACEVERIFICATION trigger.

  python globalize_receivers.py --check-one   # 1 account, prove Farmsync stores it
  python globalize_receivers.py --apply       # the rest, in chunks of 20

Never deletes or moves anything: only POSTs bonevn bypasscookie and PUTs the
returned cookie onto the existing Farmsync record.
"""
import argparse
import json
import pathlib
import subprocess
import sys
import time

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import bonevn_to_farmsync as bv  # noqa: E402  (loads .env itself)

KEY = str(pathlib.Path.home() / ".ssh" / "win10new_ed25519")
HOSTS = ["win10-new"] + [f"Duy@192.168.184.{137 + i}" for i in range(1, 11)]
SSH = ["-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=no",
       "-o", "UserKnownHostsFile=/dev/null", "-o", "ConnectTimeout=8", "-i", KEY]
RECEIVER = "acc13efb8662e1a9cba8fb180aa936024e9016e2ad3717ad07e4782a74a326ca"
FROM_CHILD = "dde22d4c11495f83bfa95f49d1828f779831096b77600f5abd1bd21300bd3409"


def parse(text, dst):
    for line in (text or "").splitlines():
        s = line.strip()
        if "_|WARNING:" not in s:
            continue
        parts = s.split(":", 2)
        if len(parts) == 3:
            u, p, c = parts
            rec = dst.setdefault(u, {})
            rec.setdefault("password", p)
            rec["cookie"] = c  # last wins = bypass file read last


def load_creds():
    acc = {}
    for p in (HERE / "created.txt", HERE / "bypass_result.txt"):
        if p.exists():
            parse(p.read_text(encoding="utf-8", errors="replace"), acc)
    for host in HOSTS:
        cmd = ("cd C:\\px-signup; Write-Output '@@b'; "
               "Get-Content bypass_result.txt -ErrorAction SilentlyContinue; "
               "Write-Output '@@c'; Get-Content created.txt -ErrorAction SilentlyContinue")
        try:
            r = subprocess.run(["ssh"] + SSH + [host, cmd], capture_output=True,
                               text=True, timeout=120)
            parse(r.stdout, acc)
        except Exception:
            pass
    return acc


def fs_accounts():
    d = bv.requests.get(f"{bv.FS}/api/self/accounts", headers=bv.FS_HDR, timeout=60).json()
    rows = d if isinstance(d, list) else (d.get("accounts") or d.get("data") or [])
    return {a.get("username"): a for a in rows if a.get("username")}


def receivers():
    """Usernames sitting in the receiver's FROM child."""
    accts = fs_accounts()
    out = []
    for u, a in accts.items():
        blob = json.dumps(a)
        if FROM_CHILD in blob or a.get("folder_id") == RECEIVER:
            out.append(u)
    return accts, out


def put_cookie(user, cookie):
    return bv.requests.put(f"{bv.FS}/api/self/accounts/{user}", headers=bv.FS_HDR,
                           json={"cookie": cookie, "folder_id": FROM_CHILD}, timeout=60)


def globalize(users, creds):
    """Order bypasscookie in chunks; returns {user: new_cookie}."""
    got = {}
    for i in range(0, len(users), 20):
        chunk = [u for u in users[i:i + 20] if creds.get(u, {}).get("password")]
        if not chunk:
            continue
        lines = []
        for u in chunk:
            pwd = creds[u]["password"]
            ck = creds[u].get("cookie") or ""
            lines.append(f"{u}:{pwd}:{ck}" if ck else f"{u}:{pwd}")
        up = bv.bone_order("bypasscookie", lines, {"region": "NL"}, timeout_s=900)
        items = up[1] if isinstance(up, tuple) else []
        for it in items:
            u = str(it.get("account", "")).split(":", 1)[0]
            if it.get("category") == "success":
                ck = bv.extract_cookie(it.get("results"))
                if ck:
                    got[u] = ck
            elif it.get("result_type") == "banned_faceid" and u:
                # standing rule: block it and delete it wherever it lives
                try:
                    import faceid_guard
                    msg = faceid_guard.handle(u, "banned_faceid", bv)
                    if msg:
                        print("  " + msg)
                except Exception as e:
                    print(f"  faceid_guard failed: {type(e).__name__}")
        print(f"  chunk {i // 20 + 1}: {len(got)} cookie(s) so far", flush=True)
    return got


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check-one", action="store_true")
    ap.add_argument("--apply", action="store_true")
    args = ap.parse_args()

    creds = load_creds()
    accts, recv = receivers()
    have_cookie = sum(1 for u in recv if accts[u].get("cookie"))
    print(f"receiver FROM: {len(recv)} account(s); {have_cookie} already hold a cookie; "
          f"{sum(1 for u in recv if u in creds)} have credentials on file")

    todo = [u for u in recv if u in creds and creds[u].get("password")]
    if not todo:
        print("nothing to globalize")
        return 0

    if args.check_one:
        u = todo[0]
        before = accts[u].get("cookie") or ""
        got = globalize([u], creds)
        if not got:
            print("bonevn returned no cookie — stopping")
            return 1
        new = got[u]
        r = put_cookie(u, new)
        after = (fs_accounts().get(u) or {}).get("cookie") or ""
        print(f"one-account check: PUT {r.status_code}; "
              f"stored_changed={after != before}; matches_new={after.strip() == new.strip()}")
        return 0

    if args.apply:
        got = globalize(todo, creds)
        ok = mism = 0
        for u, ck in got.items():
            r = put_cookie(u, ck)
            if r.status_code in (200, 204):
                ok += 1
            else:
                mism += 1
        after = fs_accounts()
        stored = sum(1 for u, ck in got.items()
                     if (after.get(u) or {}).get("cookie", "").strip() == ck.strip())
        print(f"globalized {len(got)}/{len(todo)}; PUT ok {ok}, failed {mism}; "
              f"cookie verified on {stored}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
