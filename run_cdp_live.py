"""Self-healing pure-CDP fleet: every window is an independent worker.

No batch barrier and no global kill.  Each slot loops forever:
  start its own WebView2 host (own profile/port/proxy/seed) -> run the driver
  -> if the browser or the attempt dies, kill ONLY that slot's processes
  -> pick a new fingerprint + new exit and restart immediately.

That means a crashed window #5 costs only window #5 a few seconds; windows
#1-#4 and #6 are untouched.

    python run_cdp_live.py --windows 6
"""
import argparse
import itertools
import json
import math
import os
import pathlib
import random
import re
import subprocess
import sys
import threading
import time

HERE = pathlib.Path(__file__).resolve().parent
PY = sys.executable
TEMP = pathlib.Path(os.environ.get("TEMP", "."))
OUT = HERE / "cdp_live.jsonl"

LOCK = threading.Lock()
STOP = threading.Event()
_proxy_i = itertools.count()
STATS = {"attempts": 0, "created": 0, "cdp_dead": 0, "host_gone": 0,
         "mint": 0, "refusal": 0, "no_answer": 0, "other": 0}


def proxies():
    if os.environ.get("DIRECT") == "1":
        return [""]                      # home connection, no proxy at all
    p = HERE / "proxy.txt"
    rows = [l.strip() for l in p.read_text(encoding="utf-8", errors="replace").splitlines() if l.strip()] if p.exists() else []
    if os.environ.get("PREFER_BR") == "1":        # legacy: pin the pool to BR
        br = [r for r in rows if re.search(r"country-BR-", r)]
        rows = br or rows
    # POOL_PROVIDER picks one vendor's lines: "vaultproxies" (hosting ASN),
    # "coldproxy" (mostly consumer ISP). Falls back to the full pool if empty.
    # POOL_MATCH is a raw substring filter, for testing one vendor's batch
    # (e.g. POOL_MATCH=nettify) without the scheduled refill adding others.
    raw = (os.environ.get("POOL_MATCH") or "").strip()
    if raw:
        sel = [r for r in rows if raw in r]
        if sel:
            return sel
    want = (os.environ.get("POOL_PROVIDER") or "").strip().lower()
    if want in ("vaultproxies", "vp"):
        sel = [r for r in rows if "vaultproxies" in r]
        if sel:
            return sel
    if want in ("coldproxy", "cp", "residential"):
        sel = [r for r in rows if "coldproxy" in r]
        if sel:
            return sel
    if os.environ.get("RESIDENTIAL_ONLY") == "1":
        # a hosting ASN is the single strongest exit signal there is; keep those
        # lines out of the signup pool (the API-only globalize step can have them)
        res = [r for r in rows if "coldproxy" in r]
        if res:
            return res
    return rows


# --- exit-IP lease pool: a line is handed to exactly one live attempt ---------
_LANE = threading.Lock()
_FREE = []
_LEASED_LINES = set()
_FAILS = {}      # line -> consecutive connection failures
_BAD = {}        # line -> evicted_at (probation, retried after 30 min)
_BAD_TTL = 1800
_ALIVE = {}      # line -> last successful liveness probe
_ALIVE_TTL = 90  # re-probe a healthy line at most this often


def _line_alive(line, timeout=6):
    """Cheap end-to-end check through the proxy.

    The pool's own refill never actually tests a session, so a dead one used to
    cost a full ~100 s attempt ending in 'page still loading'. A single HTTPS
    request through the proxy costs ~0.3-1 s and tells us the truth.
    """
    try:
        import requests as _rq
        p = line if "://" in line else "http://" + line
        r = _rq.get("https://www.gstatic.com/generate_204",
                    proxies={"http": p, "https": p}, timeout=timeout)
        return r.status_code in (200, 204)
    except Exception:
        return False



def _sync_pool():
    """Keep the free list in step with proxy.txt: never re-add an evicted line,
    never duplicate a line that is currently leased."""
    rows = [r for r in proxies() if r not in _BAD]
    with _LANE:
        free_now = set(_FREE)
        if free_now | _LEASED_LINES != set(rows):
            keep = [r for r in rows if r not in _LEASED_LINES]
            _FREE[:] = keep
            random.shuffle(_FREE)


_LEASED = [0]


def acquire_line():
    _sync_pool()
    while not STOP.is_set():
        with _LANE:
            if _FREE:
                line = _FREE.pop()
                bad_at = _BAD.get(line)
                if bad_at and (time.time() - bad_at) < _BAD_TTL:
                    continue
                if bad_at:
                    _BAD.pop(line, None)   # probation served, give it another go
                # probe before spending an attempt: a dead session otherwise
                # burns ~100 s and ends as 'page still loading'
                ok_at = _ALIVE.get(line, 0)
                if time.time() - ok_at > _ALIVE_TTL:
                    if not _line_alive(line):
                        _BAD[line] = time.time()
                        continue
                    _ALIVE[line] = time.time()
                _LEASED_LINES.add(line)
                return line
        time.sleep(0.25)
    return None


def release_line(line, failed=False):
    """Return a line to the pool, or evict it after repeated dead-exit errors.

    A dead session otherwise stays in the pool forever and keeps costing
    attempts; three consecutive connection failures retires it.
    """
    if not line:
        return
    with _LANE:
        _LEASED_LINES.discard(line)
        if failed:
            _FAILS[line] = _FAILS.get(line, 0) + 1
            if _FAILS[line] >= 3:
                _BAD[line] = time.time()
                _FAILS.pop(line, None)
                print(f"  pool: evicted a dead exit ({len(_BAD)} retired, "
                      f"{len(_FREE)} left)", flush=True)
                return
        else:
            _FAILS.pop(line, None)
        if line not in _FREE and line not in _BAD:
            _FREE.append(line)



_CPU_TS = [0.0]
_CPU_VAL = [0.0]
_ATTEMPTS = {}


def cpu_load():
    """Total CPU 0-100, read in-process.

    This used to spawn `typeperf -sc 1` on every launch decision: a heavyweight
    process creation (PDH init, ~1 s) at 44 slots, which itself added CPU and
    made the headroom gate thrash near the ceiling. psutil reads the same
    counter in-process; the value is cached for 5 s so a burst of slots asking
    at once costs one read.
    """
    now = time.time()
    if now - _CPU_TS[0] < 5:
        return _CPU_VAL[0]
    try:
        import psutil
        # interval=0.1 blocks for 100 ms but is accurate; interval=None returned
        # a flat 100 on one host (real load 11%) which pinned the launch gate
        # shut and stopped the fleet from spawning anything at all.
        val = psutil.cpu_percent(interval=0.1)
    except Exception:
        val = 0.0
    _CPU_TS[0], _CPU_VAL[0] = now, val
    return val


def wait_for_headroom(limit=None):
    """Do not launch a new host into a saturated CPU: at 90%+ a WebView2 host
    takes minutes to boot (measured 270s, often never), which is what produced
    the cdp_dead/host_gone columns."""
    limit = limit or int(os.environ.get("CPU_LAUNCH_LIMIT", "85"))
    while not STOP.is_set():
        if cpu_load() < limit:
            return
        time.sleep(5)


def cdp_alive(port):
    import requests
    try:
        # A machine-level proxy (WinINET/registry) makes requests tunnel even a
        # 127.0.0.1 call through it, which reports a healthy browser as gone.
        s = requests.Session()
        s.trust_env = False
        return s.get(f"http://127.0.0.1:{port}/json/list", timeout=2).status_code == 200
    except Exception:
        return False


KEEP_ENV = {"WV2_CLEAR_CACHE", "WV2_CLEAR_STATE", "BLOCK_ADS",
            "PROFILE_WIPE_EVERY", "WV2_EXTRA_ARGS", "RENDER_WAIT", "REOPEN_WAIT"}


def clean_env(extra):
    # WV2_*/STEALTH_* are dropped so a stale parent value cannot leak into a
    # child; the toggles we tune from the launcher must survive that sweep.
    drop = {k for k in os.environ
            if k.startswith(("WV2_", "STEALTH_", "CLICKD_")) and k not in KEEP_ENV}
    env = {k: v for k, v in os.environ.items() if k not in drop}
    env.update(extra)
    env["PYTHONNET_RUNTIME"] = "netfx"
    return env


def _make_job():
    """A Windows job object that kills its whole tree when the handle closes.

    This replaces the per-attempt `Get-CimInstance Win32_Process | Where-Object
    CommandLine -like ...` sweep: that spawned a full PowerShell runtime, JIT and
    all, and enumerated every process on the box — the single largest avoidable
    CPU sink we had (44 slots cycling every 2-3 min).
    """
    try:
        import ctypes
        from ctypes import wintypes

        class IO_COUNTERS(ctypes.Structure):
            _fields_ = [("ReadOperationCount", ctypes.c_ulonglong),
                        ("WriteOperationCount", ctypes.c_ulonglong),
                        ("OtherOperationCount", ctypes.c_ulonglong),
                        ("ReadTransferCount", ctypes.c_ulonglong),
                        ("WriteTransferCount", ctypes.c_ulonglong),
                        ("OtherTransferCount", ctypes.c_ulonglong)]

        class BASIC_LIMIT(ctypes.Structure):
            _fields_ = [("PerProcessUserTimeLimit", wintypes.LARGE_INTEGER),
                        ("PerJobUserTimeLimit", wintypes.LARGE_INTEGER),
                        ("LimitFlags", wintypes.DWORD),
                        ("MinimumWorkingSetSize", ctypes.c_size_t),
                        ("MaximumWorkingSetSize", ctypes.c_size_t),
                        ("ActiveProcessLimit", wintypes.DWORD),
                        ("Affinity", ctypes.c_size_t),
                        ("PriorityClass", wintypes.DWORD),
                        ("SchedulingClass", wintypes.DWORD)]

        class EXT_LIMIT(ctypes.Structure):
            _fields_ = [("BasicLimitInformation", BASIC_LIMIT),
                        ("IoInfo", IO_COUNTERS),
                        ("ProcessMemoryLimit", ctypes.c_size_t),
                        ("JobMemoryLimit", ctypes.c_size_t),
                        ("PeakProcessMemoryUsed", ctypes.c_size_t),
                        ("PeakJobMemoryUsed", ctypes.c_size_t)]

        k32 = ctypes.WinDLL("kernel32", use_last_error=True)
        k32.CreateJobObjectW.restype = ctypes.c_void_p
        job = k32.CreateJobObjectW(None, None)
        if not job:
            return None
        info = EXT_LIMIT()
        info.BasicLimitInformation.LimitFlags = 0x2000   # KILL_ON_JOB_CLOSE
        k32.SetInformationJobObject(ctypes.c_void_p(job), 9,
                                    ctypes.byref(info), ctypes.sizeof(info))
        return job
    except Exception:
        return None


def _assign_job(job, proc):
    try:
        import ctypes
        k32 = ctypes.WinDLL("kernel32", use_last_error=True)
        return bool(k32.AssignProcessToJobObject(ctypes.c_void_p(job),
                                                 ctypes.c_void_p(int(proc._handle))))
    except Exception:
        return False


def kill_slot(host_proc, job=None):
    """Reap this slot's whole process tree. Job object first, taskkill second."""
    if job:
        try:
            import ctypes
            k32 = ctypes.WinDLL("kernel32", use_last_error=True)
            k32.TerminateJobObject(ctypes.c_void_p(job), 1)
            k32.CloseHandle(ctypes.c_void_p(job))
            return
        except Exception:
            pass
    try:
        if host_proc is not None:
            subprocess.run(["taskkill", "/F", "/T", "/PID", str(host_proc.pid)],
                           capture_output=True, timeout=30)
    except Exception:
        pass


def classify(text):
    if "ACCOUNT CREATED" in text:
        return "created"
    if "mint check: giving up" in text:
        return "px_reject"
    if ("ERR_PROXY_CONNECTION_FAILED" in text or "ERR_TUNNEL_CONNECTION_FAILED" in text
            or "ProxyError" in text or "ERR_PROXY_AUTH" in text):
        return "proxy_dead"
    if "mint failed after retries" in text:
        return "mint"
    if "CDP DEAD" in text:
        return "cdp_dead"
    if "px hold challenge up" in text:
        return "px_hold"
    if "submit swallowed" in text:
        return "blocked"
    if "refusal screen detected:" in text:
        return "refusal"
    if "[sig] signup answered" in text:
        return "refusal"
    if "no answer" in text:
        return "no_answer"
    # NB: a bare "10061" used to match inside account names (SilverPhoenix510061)
    # and tagged healthy attempts as host failures. Require the WinSock context.
    if ("ConnectionError" in text or "WinError 10061" in text
            or "actively refused" in text or "Max retries exceeded" in text):
        return "host_gone"
    if "host did not boot" in text:
        return "host_gone"
    return "other"


_IP_CACHE = {}
_IP_LOCK = threading.Lock()


def exit_ip(proxy, sess, ttl=900):
    """The IP Roblox actually sees for this line.

    The jsonl used to record only the session token, so "same pool, worse
    answer" could not be told apart from "the pool moved under us": every
    refusal was unattributable to an address. One tiny request per line,
    cached for the line's life, makes the address part of the record.
    """
    now = time.time()
    with _IP_LOCK:
        hit = _IP_CACHE.get(sess)
    if hit and now - hit[1] < ttl:
        return hit[0]
    ip = ""
    try:
        import requests as _rq

        r = _rq.get("http://api.ipify.org?format=json", timeout=6,
                    proxies={"http": proxy, "https": proxy})
        ip = r.json().get("ip", "")
    except Exception:
        ip = ""
    with _IP_LOCK:
        _IP_CACHE[sess] = (ip, now)
    return ip


_SESS_ALPHABET = "abcdefghijklmnopqrstuvwxyz0123456789"


def sticky_line(url):
    """dc_unlim hands out a new exit on every request; only a -session-<id>
    username pins one. With a plain username the page and the challenge token
    are minted from one address and the signup POST leaves from another, which
    is refused 2-3 s later. One id per attempt = one address for the attempt.
    """
    if not url or "-session-" in url or "@" not in url:
        return url
    try:
        scheme, rest = url.split("://", 1)
        userpass, hostport = rest.rsplit("@", 1)
        user, pwd = userpass.split(":", 1)
        sid = "".join(random.choice(_SESS_ALPHABET) for _ in range(10))
        return f"{scheme}://{user}-session-{sid}:{pwd}@{hostport}"
    except Exception:
        return url


def run_attempt(slot, proxy, seed):
    proxy = sticky_line(proxy)
    port = 9240 + slot
    # One profile per slot, reused for every attempt. A timestamped tag created a
    # fresh profile per attempt (3086 dirs / ~53 GB on a 80 GB guest, which filled
    # the disk and killed every host launch until the dirs were deleted).
    tag = f"wv2_live_{slot:02d}"
    # Alternate between two directories and delete the idle one at the START of
    # each attempt. Deleting right after kill_slot() did not work: the WebView2
    # children still hold the directory, and ignore_errors swallowed the failure,
    # so one profile silently carried every account for the whole run.
    import shutil as _shp
    parity = _ATTEMPTS.get(slot, 0) % 2
    profile = TEMP / f"{tag}_{parity}"
    stale = TEMP / f"{tag}_{1 - parity}"
    for _ in range(6):
        if not stale.exists():
            break
        _shp.rmtree(stale, ignore_errors=True)
        if stale.exists():
            time.sleep(0.5)
    profile.mkdir(parents=True, exist_ok=True)
    drv_log = HERE / f"live_{slot}_drv.log"
    m_reg = re.search(r"country-([A-Z]{2})-", proxy) or re.search(r"-geo-([a-z]{2})-", proxy)
    reg = m_reg.group(1).upper() if m_reg else "??"
    m_ses = re.search(r"session-([a-z0-9]+)", proxy) or re.search(r"-sess-([a-z0-9]+)", proxy)
    sess = m_ses.group(1) if m_ses else "?"
    ip = exit_ip(proxy, sess)
    t0 = time.time()

    host = subprocess.Popen(
        [PY, "-u", "webview2_host.py"], cwd=str(HERE),
        env=clean_env({"WV2_PROFILE": str(profile), "WV2_PORT": str(port),
                       # the host must not load the site itself: the driver
                       # installs the identity on a blank page first, then
                       # navigates, so the document an anti-bot script samples
                       # at start already carries the session's fingerprint
                       "WV2_START_URL": "about:blank",
                       "WV2_PROXY": proxy, "WV2_SEED": seed,
                       # clean_env() drops WV2_* by default; the profile
                       # template has to survive that sweep or the host starts
                       # from an empty cookie jar again
                       "WV2_TEMPLATE": os.environ.get("WV2_TEMPLATE", "")}),
        stdout=open(HERE / f"live_{slot}_host.log", "w"), stderr=subprocess.STDOUT,
        creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
    job = _make_job()
    if job and not _assign_job(job, host):
        job = None

    kind, user, text = "other", "", ""
    ok = False
    try:
        # Adaptive readiness probe: a warm host is usually up in ~150 ms, so a
        # fixed 1 s poll wasted up to a second per attempt (pure latency, no
        # work behind it) and cost 44 wakeups/s across the fleet. Bounded first
        # probe, geometric growth, 1 s ceiling, hard 30 s give-up.
        delay = 0.05
        deadline = time.time() + int(os.environ.get("CDP_BOOT_DEADLINE", "90"))
        while True:
            if STOP.is_set():
                raise RuntimeError("stopping")
            if cdp_alive(port):
                break
            if time.time() >= deadline:
                kind = "host_gone"
                raise RuntimeError("host did not boot")
            time.sleep(delay)
            delay = min(delay * 2, 1.0)
        # One deadline for every failure kind, taken from the success envelope of
        # THIS host (created p99 x ~1.15). Patching individual waits left other
        # stalls free to run for minutes; a hard cap bounds them all.
        _dl = int(os.environ.get("ATTEMPT_DEADLINE", "0"))
        _tag = f"s{slot}x{int(time.time() * 1000) % 10_000_000}"
        _TAGS[slot] = _tag
        _spool = HERE / "out"
        _before = ({p.name for p in _spool.glob("*.txt")} if _spool.exists() else set())
        with open(drv_log, "w") as fh:
            try:
                subprocess.run([PY, "-u", "stealth_driver.py"], cwd=str(HERE),
                               stdout=fh, stderr=subprocess.STDOUT,
                               timeout=_dl if _dl > 0 else 900,
                               env=clean_env({"WV2_PORT": str(port), "WV2_PROXY": proxy,
                                              "STEALTH_CDP": "1", "STEALTH_SEED": seed,
                                              "STEALTH_TAG": _tag}))
            except subprocess.TimeoutExpired:
                print(f"  w{slot}: deadline {_dl}s hit", flush=True)
        text = drv_log.read_text(encoding="utf-8", errors="replace")
        kind = classify(text)
        ok = kind == "created"
        m = re.search(r"saved (\S+) to created\.txt", text)
        user = m.group(1) if m else ""
        if not ok and _dl > 0:
            # a save can land moments before the kill. Claim ONLY files carrying
            # this attempt's tag: scanning for "any new file" counted other
            # slots' saves as ours under concurrency.
            _mine = [q for q in _spool.glob(f"*_{_tag}_*.txt")]
            if _mine:
                ok, kind = True, "created"
                user = _mine[0].stem.split("_")[0]
    except Exception as e:
        text += f"\nRUNNER {type(e).__name__}: {e}\n"
        if kind != "host_gone":
            kind = classify(text)
    finally:
        kill_slot(host, job)
        # The profile is not deleted here: the WebView2 children still hold the
        # directory at this instant, which is why this rmtree silently failed.
        # run_attempt now alternates two directories and deletes the idle one at
        # the start of the next attempt, when it is guaranteed closed.
        _ATTEMPTS[slot] = _ATTEMPTS.get(slot, 0) + 1

    dur = round(time.time() - t0, 1)
    # keep the failing attempt's log: live_<slot>_drv.log is overwritten by the
    # next attempt on this slot within ~90s, so the evidence for a cdp_dead /
    # no_answer otherwise disappears before it can be read
    if kind != "created":
        try:
            import shutil as _sh
            fdir = HERE / "failures"
            fdir.mkdir(exist_ok=True)
            _sh.copyfile(drv_log, fdir / f"{int(time.time())}_{kind}_w{slot}.log")
        except Exception:
            pass
    with LOCK:
        STATS["attempts"] += 1
        STATS[kind] = STATS.get(kind, 0) + 1
        if ok:
            STATS["created"] += 1
        with open(OUT, "a", encoding="utf-8") as f:
            f.write(json.dumps({"slot": slot, "kind": kind, "ok": ok, "user": user,
                                "seed": seed, "exit": reg, "sess": sess, "ip": ip,
                                "dur_s": dur, "ts": time.time()}) + "\n")
        print(f"  w{slot}: {kind:10s} {dur:6.1f}s {reg}/{sess}/{ip or '-'}" + (f" -> {user}" if ok else ""),
              flush=True)
    return ok, kind


def globalize_now(user, pwd, cookie, proxy):
    """Globalize the account on the SAME exit that created it, immediately.

    A fresh .ROBLOSECURITY is IP-bound for its first minutes, so running it
    through a different region later (the old import chain) returns 401 and the
    account is lost before it can be imported.
    """
    try:
        import globalize as gz
    except Exception as e:
        print(f"  globalize: import failed ({type(e).__name__})", flush=True)
        return False
    for attempt in range(2):
        try:
            new_cookie, stage = gz.globalize(cookie, proxy)
        except Exception as e:
            new_cookie, stage = None, f"exc_{type(e).__name__}"
        if new_cookie:
            # Spool the result instead of appending bypass_result.txt: a second
            # writer plus the host's truncate caused "used by another process".
            try:
                sp = HERE / "out"
                sp.mkdir(exist_ok=True)
                (sp / f"g_{user}_{int(time.time() * 1000)}.txt").write_text(
                    f"G|{user}|{pwd}|{new_cookie}\n", encoding="utf-8")
            except Exception:
                pass
            print(f"  globalize: {user} ok (same exit, attempt {attempt+1})", flush=True)
            return True
        print(f"  globalize: {user} stage={stage} (attempt {attempt+1})", flush=True)
        time.sleep(2)
    return False


_TAGS = {}


def worker(slot, stagger, windows):
    time.sleep(stall(stagger, slot))
    while not STOP.is_set():
        # a line is leased to this attempt only -- two windows can never share
        # an exit, even when their attempts run at different speeds
        wait_for_headroom()
        proxy = acquire_line()
        if not proxy:
            time.sleep(2)
            continue
        seed = str(random.randint(10_000, 99_999_999))
        ok, kind = False, "other"
        try:
            ok, kind = run_attempt(slot, proxy, seed)
        except Exception:
            pass
        finally:
            failed = kind == "proxy_dead"
            if ok:
                # newest spooled account (one file per account, written by the
                # driver) — reading created.txt raced with the host's pull+clear
                try:
                    spool = HERE / "out"
                    _tag = _TAGS.get(slot, "")
                    mine = list(spool.glob(f"*_{_tag}_*.txt")) if _tag else []
                    files = mine or sorted(
                        (p for p in spool.glob("*.txt") if not p.name.startswith("g_")),
                        key=lambda p: p.stat().st_mtime, reverse=True)
                    last = files[0].read_text(encoding="utf-8", errors="replace").strip()
                    if last.startswith("C|"):
                        _, _u, _p, _c = last.split("|", 3)
                    else:
                        _u, _p, _c = last.split(":", 2)
                    ok_g = globalize_now(_u.strip(), _p.strip(), _c.strip(), proxy)
                    # only drop the spool file when a G record exists: on a
                    # failed globalize the account must still reach the host
                    if ok_g:
                        files[0].unlink(missing_ok=True)
                except Exception as e:
                    print(f"  globalize: cannot read spool ({type(e).__name__})", flush=True)
            release_line(proxy, failed)
        # short, jittered breather for THIS slot only
        time.sleep(random.uniform(2, 6))


def stall(stagger, slot):
    return slot * stagger + random.uniform(0, 3)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--windows", type=int, default=6)
    ap.add_argument("--stagger", type=float, default=8.0)
    a = ap.parse_args()

    if not proxies():
        raise SystemExit("proxy.txt is empty")
    # clean only leftovers from previous *runs*: orphan hosts hold ports 9240+
    # (their profile lives in the environment, not the command line, so match
    # the process name) plus any WebView2 still using a wv2_live profile
    try:
        subprocess.run(["powershell", "-NoProfile", "-Command",
                        "Get-CimInstance Win32_Process | Where-Object { "
                        "($_.Name -like 'python*' -and $_.CommandLine -match 'webview2_host') -or "
                        "($_.CommandLine -like '*wv2_live*') } | "
                        "ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"],
                       capture_output=True, timeout=90)
    except Exception:
        pass
    time.sleep(3)

    # profiles are per-slot now; clear any left by a previous run so they cannot
    # accumulate across restarts (nothing is running at this point)
    try:
        import shutil
        for d in TEMP.glob("wv2_live*"):
            if d.is_dir():
                shutil.rmtree(d, ignore_errors=True)
        print("stale wv2 profiles cleared", flush=True)
    except Exception as e:
        print(f"profile sweep skipped: {type(e).__name__}", flush=True)

    print(f"self-healing CDP fleet: {a.windows} independent window(s), "
          f"stagger {a.stagger:.0f}s — a dead window restarts alone", flush=True)
    threads = [threading.Thread(target=worker, args=(s, a.stagger, a.windows), daemon=True)
               for s in range(a.windows)]
    for t in threads:
        t.start()
    try:
        while True:
            time.sleep(60)
            with LOCK:
                s = dict(STATS)
            print(f"[1m] attempts={s['attempts']} created={s['created']} "
                  f"cdp_dead={s.get('cdp_dead',0)} host_gone={s.get('host_gone',0)} "
                  f"mint={s.get('mint',0)} refusal={s.get('refusal',0)}", flush=True)
    except KeyboardInterrupt:
        STOP.set()


if __name__ == "__main__":
    main()
