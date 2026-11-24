"""Standing rule: an account whose bonevn globalize returns `banned_faceid` is dead.

It must never reach a farm again, and any copy already sitting in FarmSync or
ZeroFarm must be removed (record backed up first). Names go onto both block
lists, which the 10-minute / 30-minute sync jobs spread to every host.

Called from run_bridge_batch on a failed bypass row, and from
globalize_receivers on a failed receiver.
"""
import json
import pathlib
import time

import requests

HERE = pathlib.Path(__file__).resolve().parent
BACKUP = pathlib.Path(r"C:/Users/ADMIN/Desktop/Eldorado Uploader/eldorado/deleted_banned_faceid.jsonl")
BLOCK = HERE / "farmsync_block.txt"
SKIP = HERE / "zerofarm_skip.txt"


def _block(username):
    for p in (BLOCK, SKIP):
        have = set(p.read_text(encoding="utf-8").splitlines()) if p.exists() else set()
        if username not in have:
            have.add(username)
            p.write_text("\n".join(sorted(x for x in have if x)) + "\n", encoding="utf-8")


def _backup(payload):
    try:
        BACKUP.parent.mkdir(parents=True, exist_ok=True)
        with open(BACKUP, "a", encoding="utf-8") as fh:
            fh.write(json.dumps(payload) + "\n")
    except Exception:
        pass


def _delete_farmsync(username, bv):
    try:
        r = bv.requests.get(f"{bv.FS}/api/self/accounts", headers=bv.FS_HDR, timeout=60)
        rows = r.json()
        rows = rows if isinstance(rows, list) else (rows.get("accounts") or rows.get("data") or [])
        rec = next((a for a in rows if a.get("username") == username), None)
        if not rec:
            return False
        _backup({"deleted_at": time.time(), "farm": "farmsync", "reason": "banned_faceid",
                 "record": rec})
        bv.requests.delete(f"{bv.FS}/api/self/accounts/{username}", headers=bv.FS_HDR, timeout=60)
        return True
    except Exception:
        return False


def _delete_zerofarm(username):
    """Only when this host has the ZeroFarm key; costs one listing."""
    try:
        import zerofarm_bridge as z
        accts = z.server_accounts()
        rec = accts.get(username)
        if not rec:
            return False
        _backup({"deleted_at": time.time(), "farm": "zerofarm", "reason": "banned_faceid",
                 "record": rec})
        z.api("DELETE", f"/accounts/{rec['id']}")
        return True
    except Exception:
        return False


def handle(username, result_type, bv=None):
    """Apply the rule. Returns a short status string for logging."""
    if str(result_type) != "banned_faceid" or not username:
        return ""
    _block(username)
    gone_fs = _delete_farmsync(username, bv) if bv is not None else False
    gone_zf = _delete_zerofarm(username)
    return f"banned_faceid: {username} blocked" + \
           (" + removed(farmsync)" if gone_fs else "") + \
           (" + removed(zerofarm)" if gone_zf else "")
