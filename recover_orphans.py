"""Recover accounts that were created but never globalized (no G| record).

These are real accounts: created.txt holds their user:password:cookie. They were
stranded by the globalize NameError, so db_handoff (which takes post-bypass rows
only) never saw them.

Default is a DRY RUN: it prints what would be sent and changes nothing.

    python recover_orphans.py              # report only
    python recover_orphans.py --apply      # hand them to the database

Respects the same skip lists as the normal path (farmsync_hold, farmsync_all,
zerofarm_skip, never_import_live, db_handed dedupe).
"""
import argparse
import json
import os
import subprocess
import sys

REPO = os.path.dirname(os.path.abspath(__file__))
DB = r"C:\Users\ADMIN\Desktop\Eldorado Uploader\eldorado\accounts_db.py"
HANDED = os.path.join(REPO, "db_handed.json")
SKIP_FILES = ("farmsync_hold.txt", "farmsync_all.txt", "zerofarm_skip.txt",
              "never_import_live.txt", "farmsync_block.txt")


def users_of(path):
    out = set()
    if not os.path.exists(path):
        return out
    for ln in open(path, encoding="utf-8", errors="replace"):
        ln = ln.strip()
        if ln and ln.count(":") >= 2:
            out.add(ln.split(":", 1)[0])
    return out


def skip_set():
    s = set()
    for f in SKIP_FILES:
        p = os.path.join(REPO, f)
        if os.path.exists(p):
            for ln in open(p, encoding="utf-8", errors="replace"):
                u = ln.strip().split(":", 1)[0]
                if u:
                    s.add(u)
    return s


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--apply", action="store_true")
    a = ap.parse_args()

    created_lines = {}
    for ln in open(os.path.join(REPO, "created.txt"), encoding="utf-8", errors="replace"):
        ln = ln.strip()
        if ln.count(":") >= 2:
            created_lines.setdefault(ln.split(":", 1)[0], ln)

    globalized = users_of(os.path.join(REPO, "bypass_result.txt"))
    handed = set(json.load(open(HANDED))) if os.path.exists(HANDED) else set()
    skip = skip_set()

    orphans = [u for u in created_lines
               if u not in globalized and u not in handed and u not in skip]

    print(f"created unique        = {len(created_lines)}")
    print(f"globalized unique     = {len(globalized)}")
    print(f"already handed        = {len(handed)}")
    print(f"in skip lists         = {len(skip)}")
    print(f"RECOVERABLE ORPHANS   = {len(orphans)}")

    if not orphans:
        return 0
    if not a.apply:
        print("dry run: pass --apply to hand these to the database")
        print("sample:", orphans[:3])
        return 0

    payload = "\n".join(created_lines[u] for u in orphans) + "\n"
    r = subprocess.run([sys.executable, DB, "import", "-", "--source", "signup"],
                       input=payload, text=True, capture_output=True)
    print((r.stdout or "").strip() or (r.stderr or "").strip())
    if r.returncode == 0:
        handed |= set(orphans)
        json.dump(sorted(handed), open(HANDED, "w"))
        print(f"recorded {len(orphans)} as handed")
    return 0 if r.returncode == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
