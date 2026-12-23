#!/usr/bin/env python3
"""capcha_pull.py - infinite captcha-locked pull -> LDPlayer autojoin worker (hoang10).

Runs on ADMIN's desktop (192.168.100.176, can reach the dashboard API at 192.168.100.106:5000).
Every POLL seconds:
  1. GET /api/local/v1/accounts?source=zerofarm|wservice  -> filter captcha-locked rows
  2. GET /api/local/v1/credentials/list?source=...        -> keep names with has_password && has_cookie
  3. names not yet queued -> POST /api/local/v1/credentials/batch (<=50 per call)
  4. append "Name:<cookie>" lines to capcha_outbox.txt -> scp to hoang10 C:/px-signup/new_cookies.txt
  5. pull back hoang10 autojoin_state.json -> reconcile local state
READ-ONLY against the dashboard API (GETs + the batch read POST); never writes back, never touches bonevn.
"""
import json, os, subprocess, sys, time, urllib.request, urllib.error, urllib.parse
from collections import Counter

HERE = os.path.dirname(os.path.abspath(__file__))
KEYFILE = r"C:\Users\ADMIN\Desktop\local-api-key.txt"
BASE = "http://192.168.100.106:5000/api/local/v1"
STATE = os.path.join(HERE, "capcha_state.json")
OUTBOX = os.path.join(HERE, "capcha_outbox.txt")
LOGF = os.path.join(HERE, "capcha_pull.log")
REMOTE_STATE = os.path.join(HERE, "capcha_remote_state.json")
SSHKEY = os.path.expanduser("~/.ssh/dedicated_ed25519")
HOST = "ADMIN@100.115.116.16"
RDIR = "C:/px-signup/"
POLL = 60
NOISE = ("post-quantum", "openssh", "store now", "warning")


def log(msg):
    line = time.strftime("%m-%d %H:%M:%S ") + msg
    print(line, flush=True)
    try:
        with open(LOGF, "a", encoding="utf-8") as f:
            f.write(line + "\n")
    except Exception:
        pass


def _key():
    return open(KEYFILE, "rb").read().strip().decode()


def _req(url, data=None, timeout=90):
    hdrs = {"X-Local-Key": _key()}
    body = None
    if data is not None:
        body = json.dumps(data).encode()
        hdrs["Content-Type"] = "application/json"
    r = urllib.request.Request(url, data=body, headers=hdrs, method="POST" if body is not None else "GET")
    with urllib.request.urlopen(r, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8", "replace"))


def get(path):
    return _req(BASE + path)


def post(path, payload):
    return _req(BASE + path, payload)


# ---- captcha-queue fallback: accounts posted by farm sessions carry their login in the
# queue request (POST /api/captcha-queue/<account_id>/login -> cookie), not in credentials/list.
DASH = "http://192.168.100.106:5000"


def queue_pending():
    try:
        return _req(DASH + "/api/captcha-queue").get("pending") or []
    except Exception as e:
        log("queue list err %r" % e)
        return []


def queue_login(account_id):
    return _req(DASH + "/api/captcha-queue/" + urllib.parse.quote(str(account_id)) + "/login", {})


def _scp_base():
    exe = r"C:\Program Files\Git\usr\bin\scp.exe"
    if not os.path.exists(exe):
        exe = "scp"
    return [exe, "-q", "-o", "BatchMode=yes", "-o", "ConnectTimeout=25", "-o", "StrictHostKeyChecking=no",
            "-o", "UserKnownHostsFile=/dev/null", "-i", SSHKEY]


def scp_to(local, remote_name):
    r = subprocess.run(_scp_base() + [local, HOST + ":" + RDIR + remote_name],
                       capture_output=True, timeout=180)
    return r.returncode == 0


def scp_from(remote_name, local):
    r = subprocess.run(_scp_base() + [HOST + ":" + RDIR + remote_name, local],
                       capture_output=True, timeout=180)
    return r.returncode == 0


# ---------------- filters (per spec) ----------------
def locked_map():
    """username -> (source, id, detail) for captcha-locked, not banned, not sold."""
    out = {}
    zf = get("/accounts?source=zerofarm&limit=5000").get("accounts", [])
    for a in zf:
        s = (a.get("status") or "").lower()
        d = (a.get("status_detail") or "").lower()
        if s == "locked" and "captcha v2" in d and "banned" not in d and not a.get("sold") and not a.get("banned"):
            out[a["username"]] = ("zerofarm", a.get("zf_id"), (a.get("status_detail") or "")[:80])
    ws = get("/accounts?source=wservice&limit=5000").get("accounts", [])
    for a in ws:
        s = (a.get("status") or "").lower()
        d = (a.get("status_detail") or "").lower()
        if "banned" in s or "banned" in d or a.get("banned") or a.get("sold"):
            continue
        if "captcha" in s or "captcha" in d:
            out[a["username"]] = ("wservice", a.get("ws_id"), ((a.get("status") or "") + "/" + (a.get("status_detail") or ""))[:80])
    return out


def cred_names():
    names = set()
    for src in ("zerofarm", "wservice"):
        try:
            rows = get("/credentials/list?source=" + src).get("accounts", [])
        except Exception as e:
            log("creds/list %s err %r" % (src, e))
            continue
        for c in rows:
            if c.get("has_password") and c.get("has_cookie"):
                names.add(c["username"])
    return names


# ---------------- state ----------------
def load_state():
    try:
        return json.load(open(STATE, encoding="utf-8"))
    except Exception:
        return {"accounts": {}}


def save_state(st):
    tmp = STATE + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(st, f, indent=1)
    os.replace(tmp, STATE)


def outbox_names():
    s = set()
    try:
        for ln in open(OUTBOX, encoding="utf-8"):
            if ":" in ln:
                s.add(ln.split(":", 1)[0].strip())
    except FileNotFoundError:
        pass
    return s


def push_names(lines):
    with open(OUTBOX, "a", encoding="utf-8") as f:
        for ln in lines:
            f.write(ln + "\n")
    return scp_to(OUTBOX, "new_cookies.txt")


def sync_remote(st):
    accts = st.setdefault("accounts", {})
    if not scp_from("autojoin_state.json", REMOTE_STATE):
        return
    try:
        rem = json.load(open(REMOTE_STATE, encoding="utf-8"))
    except Exception:
        return
    for n, rec in rem.items():
        e = accts.setdefault(n, {})
        e["final"] = rec.get("final")
        e["tries"] = rec.get("tries", 1)
        if rec.get("uid"):
            e["uid"] = rec["uid"]
        e["ts"] = rec.get("ts")


def tick(st):
    accts = st.setdefault("accounts", {})
    locked = locked_map()
    cr = cred_names()
    cand = sorted(n for n in locked if n in cr)

    sync_remote(st)

    have = outbox_names()
    need = [n for n in cand if n not in accts and n not in have]
    new_lines = []
    for i in range(0, len(need), 50):
        chunk = need[i:i + 50]
        try:
            o = post("/credentials/batch", {"names": chunk})
        except Exception as e:
            log("batch err %r" % e)
            continue
        for a in o.get("accounts", []):
            nm = a.get("username")
            ck = a.get("cookie") or ""
            if nm and "_|WARNING" in ck and "\n" not in ck and "\t" not in ck:
                src, _id, detail = locked.get(nm, ("?", None, ""))
                e = accts.setdefault(nm, {})
                e["source"] = src
                e["status_detail"] = detail
                e["queued"] = time.strftime("%H:%M:%S")
                new_lines.append(nm + ":" + ck)
            elif nm:
                accts.setdefault(nm, {})["note"] = "cookie unusable"
        for nm in (o.get("missing") or []):
            accts.setdefault(nm, {})["note"] = "missing in credentials/batch"

    # ---- captcha-queue fallback (queue accounts have no credentials/list row)
    qn = 0
    qp = queue_pending()
    qneed = [x for x in qp
             if x.get("username") and x["username"] not in accts and x["username"] not in have][:30]
    for x in qneed:
        nm = x["username"]
        aid = x.get("account_id") or x.get("zf_id") or x.get("ws_id")
        try:
            o = queue_login(aid)
        except Exception as e:
            log("queue login %s err %r" % (nm, e))
            continue
        ck = o.get("cookie") or ""
        if o.get("ok") and "_|WARNING" in ck and "\n" not in ck and "\t" not in ck:
            e = accts.setdefault(nm, {})
            e["source"] = x.get("source") or "queue"
            e["status_detail"] = (x.get("lock_reason") or "")[:80]
            e["queued"] = time.strftime("%H:%M:%S")
            e["origin"] = "queue"
            new_lines.append(nm + ":" + ck)
            qn += 1
        else:
            accts.setdefault(nm, {})["note"] = "queue login unusable"

    if new_lines:
        with open(OUTBOX, "a", encoding="utf-8") as f:
            for ln in new_lines:
                f.write(ln + "\n")

    total = len(outbox_names())
    if total != st.get("confirmed_lines", -1):
        if scp_to(OUTBOX, "new_cookies.txt"):
            st["confirmed_lines"] = total

    st["last_tick"] = time.strftime("%H:%M:%S")
    st["locked"] = len(locked)
    st["cand"] = len(cand)
    save_state(st)

    c = Counter((e.get("final") or ("queued" if e.get("queued") else e.get("note", "?"))) for e in accts.values())
    log("locked=%d cand=%d need=%d q=%d new=%d outbox=%d | %s" % (len(locked), len(cand), len(need), qn, len(new_lines),
                                                              total, dict(c)))


def main():
    log("capcha_pull start")
    while True:
        try:
            st = load_state()
            tick(st)
        except Exception as e:
            log("tick err: %r" % e)
        time.sleep(POLL)


if __name__ == "__main__":
    main()
