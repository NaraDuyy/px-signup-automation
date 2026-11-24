"""Delete FarmSync receivers whose bonevn globalize returned banned_faceid.

How they are identified without paying bonevn again: a successfully globalized
account now holds a DIFFERENT cookie from the one in created.txt, while a failed
one still carries the original signup cookie verbatim. So "cookie unchanged" ==
"globalize never succeeded" == the banned_faceid set.

Every record is backed up (full GET body, including cookies) before its DELETE,
and the name is added to farmsync_block.txt + zerofarm_skip.txt.

    python delete_banned_receivers.py            # dry run
    python delete_banned_receivers.py --apply
"""
import argparse
import json
import pathlib
import subprocess
import sys
import time

import requests

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import bonevn_to_farmsync as bv  # noqa: E402

KEY = str(pathlib.Path.home() / ".ssh" / "win10new_ed25519")
HOSTS = ["win10-new"] + [f"Duy@192.168.184.{137 + i}" for i in range(1, 11)]
SSH = ["-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=no",
       "-o", "UserKnownHostsFile=/dev/null", "-o", "ConnectTimeout=8", "-i", KEY]
FROM_CHILD = "dde22d4c11495f83bfa95f49d1828f779831096b77600f5abd1bd21300bd3409"
BACKUP = pathlib.Path(r"C:/Users/ADMIN/Desktop/Eldorado Uploader/eldorado/deleted_banned_faceid.jsonl")


def signup_cookies():
    """username -> cookie as written at signup (created.txt only, never bypass)."""
    out = {}
    local = HERE / "created.txt"
    if local.exists():
        for line in local.read_text(encoding="utf-8", errors="replace").splitlines():
            p = line.strip().split(":", 2)
            if len(p) == 3 and "_|WARNING:" in p[2]:
                out[p[0]] = p[2].strip()
    for host in HOSTS:
        try:
            r = subprocess.run(["ssh"] + SSH + [host,
                                "cd C:\\px-signup; Get-Content created.txt -ErrorAction SilentlyContinue"],
                               capture_output=True, text=True, timeout=120)
            for line in (r.stdout or "").replace("\r", "").splitlines():
                p = line.strip().split(":", 2)
                if len(p) == 3 and "_|WARNING:" in p[2]:
                    out.setdefault(p[0], p[2].strip())
        except Exception:
            pass
    return out


def fs_accounts():
    d = requests.get(f"{bv.FS}/api/self/accounts", headers=bv.FS_HDR, timeout=60).json()
    rows = d if isinstance(d, list) else (d.get("accounts") or d.get("data") or [])
    return {a.get("username"): a for a in rows if a.get("username")}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--apply", action="store_true")
    args = ap.parse_args()

    signup = signup_cookies()
    accts = fs_accounts()
    recv = [u for u, a in accts.items() if FROM_CHILD in json.dumps(a)
            or a.get("folder_id") == "acc13efb8662e1a9cba8fb180aa936024e9016e2ad3717ad07e4782a74a326ca"]

    banned = []
    for u in recv:
        stored = (accts[u].get("cookie") or "").strip()
        orig = (signup.get(u) or "").strip()
        if orig and stored == orig:
            banned.append(u)

    print(f"receiver {len(recv)} | unchanged cookie (=failed globalize) {len(banned)}")
    if not args.apply or not banned:
        if banned:
            print("dry run — re-run with --apply")
        return 0

    BACKUP.parent.mkdir(parents=True, exist_ok=True)
    deleted, failed = 0, 0
    with open(BACKUP, "a", encoding="utf-8") as fh:
        for u in banned:
            rec = accts.get(u) or {}
            fh.write(json.dumps({"deleted_at": time.time(), "reason": "banned_faceid",
                                 "record": rec}) + "\n")
            fh.flush()
            r = requests.delete(f"{bv.FS}/api/self/accounts/{u}", headers=bv.FS_HDR, timeout=60)
            if r.status_code in (200, 204):
                deleted += 1
            else:
                failed += 1

    # never push / never import again, on every host
    for name in ("farmsync_block.txt", "zerofarm_skip.txt"):
        p = HERE / name
        have = set(p.read_text(encoding="utf-8").splitlines()) if p.exists() else set()
        have |= set(banned)
        p.write_text("\n".join(sorted(x for x in have if x)) + "\n", encoding="utf-8")
    for host in HOSTS:
        for name in ("farmsync_block.txt", "zerofarm_skip.txt"):
            subprocess.run(["scp", "-q"] + SSH + [str(HERE / name), f"{host}:C:/px-signup/"],
                           capture_output=True, timeout=120)

    print(f"deleted {deleted} (failed {failed}); backup -> {BACKUP.name}; lists updated")
    return 0


if __name__ == "__main__":
    sys.exit(main())
