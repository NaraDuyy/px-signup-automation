#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""wv2_cdp_159.py - CDP-level (Input.dispatch*) Roblox signup in VM wv2-1 using the
NORMAL Google Chrome 159 install (C:\\Users\\ADMIN\\gc159) that just created an account
with OS-level input.

Same organic entry + layout-aware journey as wv2_os_cft.py, but ci = AutoInput (CDP).
"""
import argparse
import json
import os
import random
import shutil
import subprocess
import sys
import time

if os.environ.get("WV2_FAST") == "1":
    _tsleep = time.sleep
    _k = float(os.environ.get("WV2_FAST_K", "0.1"))
    time.sleep = lambda s: _tsleep(max(0.01, s * _k))
    time._sleep_real = _tsleep
    print("[fast] sleep scaled x%.2f" % _k, flush=True)

HERE = r"Z:\pw"
if HERE not in sys.path:
    sys.path.insert(0, HERE)

import wv2_auto as A  # noqa: E402
import wv2_os_cft as C  # noqa: E402
from wv2_auto import (LOG_DIR, make_identity, wait_port, free_port,  # noqa: E402
                      kill_tree, log)

CHROME = os.environ.get("WV2_CHROME") or r"C:\Users\ADMIN\gc159\Chrome\Application\chrome.exe"
PROF_ROOT = os.environ.get("WV2_PROF_ROOT", r"C:\Users\ADMIN\vmc")
CDP_PORT = int(os.environ.get("WV2_CDP_PORT", "9225"))
RELAY_PORT = int(os.environ.get("WV2_RELAY_PORT", "8913"))
JSONL = os.environ.get("WV2_JSONL", r"Z:\logs\wv2_cdp_159.jsonl")
SHOTS = os.environ.get("WV2_SHOTS", r"Z:\logs\wv2cdp159")
LAUNCH = "https://www.roblox.com/"
WIN_W, WIN_H = 1280, 900
TAGP = os.environ.get("WV2_TAGP", "")


SUBMIT_EXPRS = (
    "document.getElementById('signup-button')",
    "([...document.querySelectorAll('button')].find(b=>/add password/i.test(b.textContent||'')&&!b.disabled))",
    "([...document.querySelectorAll('button')].find(b=>/^(sign up|create account|continue)$/i.test((b.textContent||'').trim())&&!b.disabled))",
)


def resubmit(ci, tag):
    for ex in SUBMIT_EXPRS:
        try:
            r = A._rect_of(ci, ex)
        except Exception:
            continue
        if not r or r.get("disabled") or r["w"] < 4:
            continue
        if A._click_expr(ci, ex):
            log(tag, "resubmit click via %s" % ex[:70])
            return True
    return False


def attempt(idx, pi, proxies):
    tag = TAGP + "cdp%d" % idx
    prx = proxies[pi]
    ident = make_identity()
    profile = os.path.join(PROF_ROOT, tag)
    t0 = time.time()
    rec = {"tag": tag, "attempt": idx, "proxy_idx": pi,
           "proxy": "%s:%s" % (prx["host"], prx["port"]),
           "username": ident["username"], "password": ident["password"],
           "birthday": ident["birthday"], "ts": time.strftime("%Y-%m-%d %H:%M:%S")}
    log(tag, "start proxy#%d %s user=%s (CDP)" % (pi + 1, rec["proxy"], ident["username"]))

    if os.path.isdir(profile):
        shutil.rmtree(profile, ignore_errors=True)
    os.makedirs(PROF_ROOT, exist_ok=True)
    free_port(CDP_PORT)
    free_port(RELAY_PORT)
    os.makedirs(LOG_DIR, exist_ok=True)

    rlog = open(os.path.join(LOG_DIR, tag + ".relay.log"), "w", encoding="utf-8", errors="replace")
    relay = subprocess.Popen([sys.executable, os.path.join(HERE, "authproxy.py"),
                              str(RELAY_PORT), "%s:%s" % (prx["host"], prx["port"]),
                              "%s:%s" % (prx["user"], prx["pw"])],
                             cwd=HERE, stdout=rlog, stderr=subprocess.STDOUT)
    time.sleep(0.8)
    clog = open(os.path.join(LOG_DIR, tag + ".chrome.log"), "w", encoding="utf-8", errors="replace")
    proc = subprocess.Popen([CHROME, "--user-data-dir=" + profile,
                             "--proxy-server=http://127.0.0.1:%d" % RELAY_PORT,
                             "--no-first-run", "--no-default-browser-check",
                             "--hide-crash-restore-bubble",
                             "--window-size=%d,%d" % (WIN_W, WIN_H),
                             "--window-position=0,0",
                             "--remote-debugging-port=%d" % CDP_PORT] + C.EXTRA_FLAGS +
                            [LAUNCH], stdout=clog, stderr=subprocess.STDOUT)
    try:
        if not wait_port(CDP_PORT, 60):
            rec["outcome"] = "cdp_not_up"
            return rec
        ci = A.AutoInput(CDP_PORT, "roblox", 40)
        try:
            ci.cdp.send("Network.enable")
            ci.cdp.send("Page.enable")
        except Exception:
            pass
        if not C.ensure_rendered(ci, tag):
            rec["outcome"] = "not_rendered"
            return rec
        if not C.organic_entry(ci, tag):
            rec["outcome"] = "entry_fail"
            return rec
        if not C.ensure_rendered(ci, tag):
            rec["outcome"] = "not_rendered2"
            return rec
        layout = C.stable_form(ci, tag)
        if not layout:
            rec["outcome"] = "no_form"
            return rec
        log(tag, "layout=%s url=%s" % (layout, (ci.cdp.url() or "")[:90]))
        if layout == "wizard":
            res = A.wizard_journey(ci, ident, tag) or {}
        else:
            res = A.classic_journey(ci, ident, tag) or {}
        tries = 1
        while res.get("outcome") == "unknown_error" and tries < 4:
            tries += 1
            rest = random.uniform(60.0, 120.0)
            log(tag, "unknown_error -> rest %.0f s, press submit again (try %d)" % (rest, tries))
            time.sleep(rest)
            if not resubmit(ci, tag):
                log(tag, "resubmit: no enabled submit button found")
                break
            res = A.await_result(ci, 60) or {}
        res["tries"] = tries
        rec.update(res)
        try:
            os.makedirs(SHOTS, exist_ok=True)
            shot = os.path.join(SHOTS, tag + ".png")
            ci.cdp.shot(shot)
            rec["shot"] = shot
        except Exception as e:
            rec["shot_err"] = repr(e)[:120]
    except Exception as e:
        rec["outcome"] = "exception"
        rec["err"] = repr(e)[:220]
    finally:
        kill_tree(proc.pid)
        try:
            proc.wait(timeout=8)
        except Exception:
            pass
        try:
            relay.kill()
        except Exception:
            pass
        for f in (rlog, clog):
            try:
                f.close()
            except Exception:
                pass
        time.sleep(1.0)
        shutil.rmtree(profile, ignore_errors=True)
        rec["elapsed"] = round(time.time() - t0, 1)
        with open(JSONL, "a", encoding="utf-8") as f:
            f.write(json.dumps(rec, ensure_ascii=False) + "\n")
        log(tag, "-> %s (%ss)" % (rec.get("outcome"), rec["elapsed"]))
    return rec


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--attempts", type=int, default=1)
    ap.add_argument("--first-proxy", type=int, default=0)
    ap.add_argument("--mod", type=int, default=0)
    ap.add_argument("--rem", type=int, default=0)
    a = ap.parse_args()
    proxies = A.load_proxies()
    log("main", "CDP-159 loop: attempts=%d proxies=%d chrome=%s tagp=%s mod=%s/%s" % (a.attempts, len(proxies), CHROME, TAGP, a.mod, a.rem))
    sel = [i for i in range(len(proxies)) if i % a.mod == a.rem] if a.mod else None
    if sel is not None:
        log("main", "worker proxies: %s" % ",".join(str(i + 1) for i in sel))
    for k in range(a.attempts):
        pi = sel[k % len(sel)] if sel else (a.first_proxy + k) % len(proxies)
        attempt(k, pi, proxies)
    log("main", "ALL DONE")


if __name__ == "__main__":
    main()
