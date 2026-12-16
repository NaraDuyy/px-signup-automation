#!/usr/bin/env python3
"""auto_mark_solved.py - auto-mark autojoin joined_world accounts as solved on the local dashboard.

Runs on ADMIN's desktop (can reach the dashboard API at 192.168.100.106:5000).
Pulls hoang10's autojoin_state.json (reusing capcha_remote_state.json when fresh), and for every
record with final == joined_world that is not yet in auto_marked.json POSTs /api/local/v1/fixes
(same request as eldorado/mark_fixed.py add: accounts batch + note + by).

Usage:
    python auto_mark_solved.py            # one tick (what the scheduled task runs)
    python auto_mark_solved.py --dry      # show what would be marked, no POST
"""
import json
import os
import subprocess
import sys
import time
import urllib.request
from collections import Counter

HERE = os.path.dirname(os.path.abspath(__file__))
API = "http://192.168.100.106:5000/api/local/v1"
KEYF = r"C:\Users\ADMIN\Desktop\Eldorado Uploader\zp env\dashboard-action-api-key.txt"
SSHKEY = os.path.expanduser("~/.ssh/dedicated_ed25519")
HOST = "ADMIN@100.115.116.16"
REMOTE = "C:/px-signup/autojoin_state.json"
RSTATE = os.path.join(HERE, "capcha_remote_state.json")
LOCAL_COPY = os.path.join(HERE, "marked_state_snapshot.json")
MARKED = os.path.join(HERE, "auto_marked.json")
LOG = os.path.join(HERE, "auto_mark.log")
NOTE = "autojoin joined_world"


def log(msg):
    line = time.strftime("%m-%d %H:%M:%S ") + msg
    print(line, flush=True)
    try:
        with open(LOG, "a", encoding="utf-8") as f:
            f.write(line + "\n")
    except Exception:
        pass


def pull_state():
    try:
        if time.time() - os.path.getmtime(RSTATE) < 300:
            return json.load(open(RSTATE, encoding="utf-8"))
    except Exception:
        pass
    exe = r"C:\Windows\System32\OpenSSH\scp.exe"
    if not os.path.exists(exe):
        exe = "scp"
    r = subprocess.run([exe, "-q", "-o", "BatchMode=yes", "-o", "ConnectTimeout=25",
                        "-o", "StrictHostKeyChecking=no", "-o", "UserKnownHostsFile=/dev/null",
                        "-i", SSHKEY, HOST + ":" + REMOTE, LOCAL_COPY],
                       capture_output=True, timeout=180)
    if r.returncode != 0:
        log("scp rc=%s" % r.returncode)
        return None
    try:
        return json.load(open(LOCAL_COPY, encoding="utf-8"))
    except Exception as e:
        log("state json err %r" % e)
        return None


def load_marked():
    try:
        return json.load(open(MARKED, encoding="utf-8"))
    except Exception:
        return {}


def save_marked(d):
    tmp = MARKED + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1)
    os.replace(tmp, MARKED)


def as_list(data):
    if isinstance(data, list):
        return data
    if isinstance(data, dict):
        for k in ("fixes", "results", "items", "data", "rows"):
            if isinstance(data.get(k), list):
                return data[k]
        if data.get("fix_id"):
            return [data]
    return []


def post_fixes(names, note):
    k = open(KEYF, encoding="utf-8-sig").read().splitlines()[0].strip()
    body = json.dumps({"accounts": names, "note": note[:200], "by": "autojoin"}).encode("utf-8")
    req = urllib.request.Request(API + "/fixes", data=body,
                                 headers={"X-Action-Key": k, "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=90) as resp:
        return json.loads(resp.read().decode("utf-8", "replace"))


def tick(dry=False):
    st = pull_state()
    if not isinstance(st, dict):
        log("no state")
        return
    recs = st.get("records") if isinstance(st.get("records"), dict) else st
    marked = load_marked()
    todo = [(n, r) for n, r in recs.items()
            if isinstance(r, dict) and r.get("final") == "joined_world" and n not in marked]
    if not todo:
        return
    names = [n for n, _ in todo][:100]
    if dry:
        log("dry: would mark %d: %s" % (len(names), " ".join(names[:12])))
        return
    try:
        resp = post_fixes(names, NOTE)
    except Exception as e:
        log("POST fixes err %r" % e)
        return
    rows = as_list(resp)
    byname = {}
    for x in rows:
        acc = x.get("account") or x.get("username")
        if acc:
            byname[acc] = x
    now = time.strftime("%H:%M:%S")
    for n, r in todo:
        x = byname.get(n)
        if not x:
            continue  # not answered this round -> retry next tick
        marked[n] = {"ts": now, "status": x.get("status") or x.get("state"),
                     "fix_id": x.get("fix_id"), "holds": r.get("holds"), "vpn": r.get("vpn")}
    save_marked(marked)
    cnt = Counter(marked[n]["status"] for n in names if n in marked)
    log("marked %d: %s" % (sum(cnt.values()), dict(cnt)))


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    tick(dry="--dry" in sys.argv)
