"""harvest_wv2.py - collect wv2-created accounts -> globalize -> local accounts.db.

Sources (JSONL written by the wv2_cdp_159.py workers):
    C:\\VMs\\WV2\\stage\\logs\\wv2_multi_w*.jsonl            (VM workers, shared stage Z:)
    hoang9: C:\\wv2\\logs\\wv2_multi_w*.jsonl                (pulled with ssh 'cmd /c type ...')

Pipeline per new account (outcome == "home" with a captured .ROBLOSECURITY cookie):
    1. users API verify                      -> numeric user id
    2. append user:pass:cookie to created.txt            (standard signup handoff)
    3. globalize.globalize(cookie, proxy)   -> bypass_result.txt + bypass_at.jsonl
                                              (or globalize_fail.jsonl on failure)
    4. accounts_db.intake([user:pass:new], source="signup", push=True)  -> accounts.db

State: wv2_harvest_state.json (username -> {ts, stage, id}) - never re-processes a name.
Usage: python harvest_wv2.py [--dry] [--limit N] [--no-fetch] [--retry-failed]
"""
import calendar
import glob
import io
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.request

REPO = r"C:\Users\ADMIN\Desktop\roblox-account-checker"
ELDORADO = r"C:\Users\ADMIN\Desktop\Eldorado Uploader\eldorado"
STATE = os.path.join(REPO, "wv2_harvest_state.json")
LOCAL_GLOBS = [r"C:\VMs\WV2\stage\logs\wv2_multi_w*.jsonl"]
GL_PROXY_FILE = r"C:\VMs\WV2\stage\pw\wv2_gl_proxies.txt"
# SYSTEM (task wv2harvest runs as SYSTEM) cannot use the ADMIN-owned key: ssh
# rejects it as "too open".  The task's .bat sets WV2_SSH_KEY to a copy that
# lives in the system profile with SYSTEM as owner.
SSH_KEY = os.environ.get("WV2_SSH_KEY") or r"C:\Users\ADMIN\.ssh\handoff_agent_ed25519"
HOANG9 = "ADMIN@100.78.45.10"
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36")


def load_state():
    if os.path.exists(STATE):
        try:
            return json.load(open(STATE, encoding="utf-8"))
        except Exception:
            pass
    return {}


def save_state(st):
    # 2026-12-23: written to a second file first, then swapped. A power cut in the middle of a plain write left an unreadable file.
    with io.open(STATE + ".tmp", "w", encoding="utf-8") as f:
        f.write(json.dumps(st, ensure_ascii=False, indent=0))
        f.flush()
        os.fsync(f.fileno())
    os.replace(STATE + ".tmp", STATE)


def fetch_hoang9():
    """Return the hoang9 worker JSONL lines (all workers concatenated)."""
    cmd = ["ssh", "-i", SSH_KEY, "-o", "IdentitiesOnly=yes", "-o", "StrictHostKeyChecking=no",
           "-o", "ConnectTimeout=15", HOANG9, r"cmd /c type C:\wv2\logs\wv2_multi_w*.jsonl"]
    try:
        r = subprocess.run(cmd, capture_output=True, timeout=420)
        return r.stdout.decode("utf-8", "replace").splitlines()
    except Exception as e:
        print("hoang9 fetch failed:", e)
        return []


def load_records(fetch=True):
    lines = []
    for g in LOCAL_GLOBS:
        for f in sorted(glob.glob(g)):
            lines += io.open(f, encoding="utf-8", errors="replace").read().splitlines()
    if fetch:
        lines += fetch_hoang9()
    out = []
    for l in lines:
        l = l.strip()
        if not l.startswith("{"):
            continue
        try:
            j = json.loads(l)
        except Exception:
            continue
        out.append(j)
    return out


def verify(username):
    """users API -> numeric id or None."""
    body = json.dumps({"usernames": [username], "excludeBannedUsers": False}).encode()
    for attempt in range(4):
        try:
            req = urllib.request.Request("https://users.roblox.com/v1/usernames/users", data=body,
                                         headers={"Content-Type": "application/json", "User-Agent": UA})
            j = json.loads(urllib.request.urlopen(req, timeout=20).read())
            for d in j.get("data", []):
                if (d.get("requestedUsername") or "").lower() == username.lower():
                    return d.get("id")
            return None
        except urllib.error.HTTPError as e:
            if e.code == 429:
                time.sleep(20 + attempt * 10)
                continue
            return None
        except Exception:
            time.sleep(5)
    return BUSY


BUSY = "busy"            # the users API did not answer: the name stays for the next run (before 2026-12-23 it was written off as "notfound")


def verify_many(names):
    """users API for up to 100 names in ONE request -> {name in lower case: id}, or None when it did not answer.
    2026-12-23: one request per name ran into "too many requests" and the collector fell to 1-2 accounts a minute."""
    body = json.dumps({"usernames": names, "excludeBannedUsers": False}).encode()
    for attempt in range(3):
        try:
            req = urllib.request.Request("https://users.roblox.com/v1/usernames/users", data=body,
                                         headers={"Content-Type": "application/json", "User-Agent": UA})
            j = json.loads(urllib.request.urlopen(req, timeout=30).read())
            return {(d.get("requestedUsername") or "").lower(): d.get("id") for d in j.get("data", [])}
        except Exception:
            time.sleep(15 + attempt * 10)
    return None


def gl_proxies():
    if not os.path.exists(GL_PROXY_FILE):
        return []
    return [l.strip() for l in io.open(GL_PROXY_FILE, encoding="utf-8").read().splitlines() if l.strip()]


def known_users(path):
    s = set()
    if os.path.exists(path):
        for l in io.open(path, encoding="utf-8", errors="replace"):
            s.add(l.split(":", 1)[0].strip().lower())
    return s


def age_min(r):
    """Minutes since the signup. Both rigs run on US Pacific time (UTC-8 in winter); None = no time or a clock from before the switch."""
    try:
        t = calendar.timegm(time.strptime(str(r.get("ts"))[:19], "%Y-%m-%d %H:%M:%S")) + 8 * 3600
    except ValueError:
        return None
    m = (time.time() - t) / 60
    return m if m >= -2 else None


def main():
    dry = "--dry" in sys.argv
    fetch = "--no-fetch" not in sys.argv
    retry_failed = "--retry-failed" in sys.argv
    limit = 100
    if "--limit" in sys.argv:
        limit = int(sys.argv[sys.argv.index("--limit") + 1])
    max_age = float(sys.argv[sys.argv.index("--max-age") + 1]) if "--max-age" in sys.argv else 75.0

    st = load_state()
    recs = load_records(fetch)
    done = [r for r in recs if r.get("outcome") == "home"]
    seen = set()
    todo = []
    for r in done:
        u = (r.get("username") or "").strip()
        if not u or u in seen:
            continue
        seen.add(u)
        s = st.get(u)
        if s and s.get("stage") in ("ok", "failed", "notfound"):
            if not (retry_failed and s.get("stage") == "failed"):
                continue
        todo.append(r)
    # 2026-12-23 13:37 (Eldorado Main session): after a power cut the state file was empty, and "already_globalized" / "no_cookie" were
    # never final, so every run spent its 100 places on the same old names and no new signup reached accounts.db from 12:46 on.
    # Now: names that are already through are dropped without a request, the newest signups go first, and a signup older than
    # max_age_min is left out (a first join later than about 75 min after the signup ends in a face lock).
    through = known_users(os.path.join(REPO, "bypass_result.txt"))
    n_new = len(todo)
    todo = [r for r in todo if r["username"].strip().lower() not in through and (r.get("cookie") or "")]
    todo = sorted((r for r in todo if age_min(r) is not None and age_min(r) <= max_age), key=age_min)
    print("records=%d home=%d new=%d usable=%d" % (len(recs), len(done), n_new, len(todo)))
    if not todo:
        return

    sys.path.insert(0, REPO)
    import globalize as G  # noqa: E402

    cread = os.path.join(REPO, "created.txt")
    bres = os.path.join(REPO, "bypass_result.txt")
    bat = os.path.join(REPO, "bypass_at.jsonl")
    gfail = os.path.join(REPO, "globalize_fail.jsonl")
    created_u = known_users(cread)
    bypass_u = known_users(bres)
    proxies = gl_proxies()
    print("proxies=%d" % len(proxies))

    todo = todo[:min(limit, 100)]
    ids = verify_many([r["username"].strip() for r in todo])
    print("names answered by the users API: %s of %d" % ("none, one by one" if ids is None else len(ids), len(todo)))
    n_ok = 0
    for i, r in enumerate(todo):
        u = r["username"].strip()
        p = r.get("password") or ""
        ck = r.get("cookie") or ""
        entry = {"ts": time.strftime("%Y-%m-%d %H:%M:%S"), "tag": r.get("tag") or r.get("tagp") or ""}
        if not ck:
            entry["stage"] = "no_cookie"
            st[u] = entry
            save_state(st)
            print("  SKIP %-18s no cookie in record" % u)
            continue

        if ids is not None:
            uid = ids.get(u.lower())
            if not uid and (age_min(r) or 0) < 15:       # made only minutes ago: maybe not known there yet, next run asks again
                continue
        else:
            uid = verify(u)
            time.sleep(1.2)
        if uid == BUSY:
            continue
        if not uid:
            entry["stage"] = "notfound"
            st[u] = entry
            save_state(st)
            print("  SKIP %-18s users API found nothing" % u)
            continue
        entry["id"] = uid

        if u.lower() not in created_u:
            if not dry:
                with io.open(cread, "a", encoding="utf-8", newline="\n") as f:
                    f.write("%s:%s:%s\n" % (u, p, ck))
            created_u.add(u.lower())

        if u.lower() in bypass_u:
            entry["stage"] = "already_globalized"
            st[u] = entry
            save_state(st)
            print("  SKIP %-18s already in bypass_result.txt" % u)
            continue

        if not proxies:
            print("  STOP no proxies in", GL_PROXY_FILE)
            return

        px = proxies[i % len(proxies)]
        try:
            new, stage = G.globalize(ck, px)
        except Exception as e:
            new, stage = None, "exc_" + type(e).__name__

        if new:
            if not dry:
                with io.open(bres, "a", encoding="utf-8", newline="\n") as f:
                    f.write("%s:%s:%s\n" % (u, p, new))
                with io.open(bat, "a", encoding="utf-8", newline="\n") as f:
                    f.write(json.dumps({"user": u, "ts": time.time(), "src": "wv2"}) + "\n")
            entry["stage"] = "ok"
            n_ok += 1
            print("  OK   %-18s id=%s globalized" % (u, uid))
            if not dry:
                try:
                    if ELDORADO not in sys.path:
                        sys.path.insert(0, ELDORADO)
                    import accounts_db  # noqa: E402
                    res = accounts_db.intake(["%s:%s:%s" % (u, p, new)], source="signup", push=True)
                    entry["intake"] = {k: v for k, v in dict(res).items()}
                    print("       intake:", entry["intake"])
                except Exception as e:
                    entry["intake_err"] = repr(e)[:200]
                    print("       intake ERROR:", repr(e)[:200])
        else:
            if not dry:
                with io.open(gfail, "a", encoding="utf-8", newline="\n") as f:
                    f.write(json.dumps({"user": u, "stage": stage, "ts": time.time()}) + "\n")
            entry["stage"] = "failed"
            entry["gl_stage"] = stage
            print("  FAIL %-18s %s" % (u, stage))
        st[u] = entry
        save_state(st)
        time.sleep(1.5)
    print("harvest done: ok=%d" % n_ok)


if __name__ == "__main__":
    main()
