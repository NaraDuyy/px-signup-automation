#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""wv2_os_cft.py - OS-level (SendInput) Roblox signup loop on Chrome for Testing in VM wv2-1.

Same journey + rules as wv2_os_auto.py (the WebView2 host variant):
  * state is read through read-only CDP evaluates
  * EVERY mouse/key event is a real OS SendInput event (win32_input + human_input)
  * PX / captcha -> skip attempt; "unknown error" -> rest 60-120 s, press submit
    again (up to 3 extra presses); success -> record
Only difference: the browser is Google Chrome for Testing (real Chrome build,
ms-playwright chromium-1260) launched per attempt behind a local authproxy.
"""
import argparse
import ctypes
import json
import os
import random
import shutil
import subprocess
import sys
import time
from ctypes import wintypes

HERE = r"Z:\pw"
if HERE not in sys.path:
    sys.path.insert(0, HERE)

import win32_input as w32  # noqa: E402
import human_input as hi  # noqa: E402
import wv2_auto as A  # noqa: E402
import wv2_os_auto as OA  # noqa: E402
from wv2_auto import (LOG_DIR, START_URL, make_identity, wait_port,  # noqa: E402
                      free_port, kill_tree, log)

user32 = ctypes.windll.user32
ENUMPROC = OA.ENUMPROC
user32.GetForegroundWindow.restype = wintypes.HWND
user32.SetForegroundWindow.argtypes = [wintypes.HWND]
user32.GetCursorPos.argtypes = [ctypes.POINTER(wintypes.POINT)]
user32.EnumWindows.argtypes = [ENUMPROC, wintypes.LPARAM]

CFT = os.environ.get("WV2_CHROME") or r"C:\Users\ADMIN\AppData\Local\ms-playwright\chromium-1260\chrome-win64\chrome.exe"
_GL = os.environ.get("WV2_GL", "").strip().lower()
_GL_FLAGS = [] if _GL in ("gpu", "hw", "d3d11") else ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"]
_LEAN_FLAGS = [
    "--disable-background-networking", "--disable-component-update",
    "--disable-sync", "--disable-default-apps", "--disable-extensions",
    "--no-pings", "--metrics-recording-only",
    "--disable-client-side-phishing-detection", "--disable-domain-reliability",
    "--disable-smooth-scrolling",
    "--disable-features=Translate,MediaRouter,OptimizationHints,InterestFeedContentSuggestions,AutofillServerCommunication",
]
# NOTE: the lean set is Selenium/chromedriver's default arg list - PX flags it (0/67 homes on
# 2026-12-23 01:27 after adding it).  Off by default; only WV2_LEAN=1 turns it on.
_LEAN = os.environ.get("WV2_LEAN", "0").strip() == "1"
EXTRA_FLAGS = _GL_FLAGS + ["--webrtc-ip-handling-policy=disable_non_proxied_udp"] + (_LEAN_FLAGS if _LEAN else [])
PROF_ROOT = r"C:\Users\ADMIN\vmc"
CDP_PORT = 9225
RELAY_PORT = 8913
OS_JSONL = r"Z:\logs\wv2_os_cft.jsonl"
OS_SHOTS = r"Z:\logs\wv2oscft"
WIN_W, WIN_H = 1280, 860   # work area is 1600x860 (taskbar 40 px)


def write_jsonl(rec):
    os.makedirs(LOG_DIR, exist_ok=True)
    with open(OS_JSONL, "a", encoding="utf-8") as f:
        f.write(json.dumps(rec, ensure_ascii=False) + "\n")


# ------------------------------------------------------------- window helpers
def chrome_windows():
    out = []

    def cb(h, l):
        if user32.IsWindowVisible(h):
            c = ctypes.create_unicode_buffer(128)
            user32.GetClassNameW(h, c, 128)
            if c.value == "Chrome_WidgetWin_1":
                b = ctypes.create_unicode_buffer(256)
                user32.GetWindowTextW(h, b, 256)
                r = wintypes.RECT()
                user32.GetWindowRect(h, ctypes.byref(r))
                if ("Chrome for Testing" in b.value or "Google Chrome" in b.value) and (r.right - r.left) > 1000:
                    out.append(h)
        return True

    user32.EnumWindows(ENUMPROC(cb), 0)
    return out


def wait_chrome(timeout=60, exclude=()):
    t0 = time.time()
    while time.time() - t0 < timeout:
        for h in chrome_windows():
            if h not in exclude:
                return h
        time.sleep(0.5)
    return None


# ------------------------------------------------------------------ OS input
class CFTInput(OA.OSInput):
    """OS-input facade over a Chrome for Testing window; the page viewport is
    offset by the browser header, so w32.to_screen is re-mapped."""

    def __init__(self, port, hwnd):
        self.port = port
        self.px = 0.0
        self.py = 0.0
        self.hwnd = hwnd
        w32._HWND = hwnd
        self.cdp = OA.OSShim(self)
        self.scale = 1.0
        self.dpr = 1.0
        self.hdr = 0
        self._calibrate()
        self.fg = OA.force_fg(hwnd)
        pt = wintypes.POINT()
        user32.GetCursorPos(ctypes.byref(pt))
        ox, oy = w32.client_origin()
        self.px = (pt.x - ox) / max(self.scale, 0.01)
        self.py = (pt.y - oy - self.hdr) / max(self.scale, 0.01)
        log("cft", "window hwnd=%s dpr=%.2f hdr=%d fg=%s cursor(%.0f,%.0f)" %
            (self.hwnd, self.dpr, self.hdr, self.fg, self.px, self.py))

    def _calibrate(self, timeout=20.0):
        t0 = time.time()
        while time.time() - t0 < timeout:
            try:
                dpr = float(self.cdp.ev("devicePixelRatio") or 1.0)
                ih = float(self.cdp.ev("innerHeight") or 0)
            except Exception:
                dpr, ih = 1.0, 0.0
            cr = wintypes.RECT()
            user32.GetClientRect(self.hwnd, ctypes.byref(cr))
            ch = (cr.bottom - cr.top) or 0
            if ih > 100 and dpr > 0 and ch > ih * dpr:
                self.dpr = dpr
                self.hdr = int(round(ch - ih * dpr))
                self.scale = dpr
                w32._scale = dpr
                _d, _h = dpr, self.hdr

                def _ts(cx, cy, _d=_d, _h=_h):
                    ox, oy = w32.client_origin()
                    return (int(round(ox + cx * _d)),
                            int(round(oy + _h + cy * _d)))

                w32.to_screen = _ts
                return True
            time.sleep(0.4)
        return False


# ------------------------------------------------------- page-ready helpers
def _state(ci):
    try:
        return ci.cdp.ev("document.readyState+'#'+(document.body?document.body.innerText.length:0)")
    except Exception:
        return ""


def ensure_rendered(ci, tag, tries=4):
    """The SPA sometimes sits on an empty body after readyState=complete -> reload."""
    for k in range(tries):
        t0 = time.time()
        ok = False
        while time.time() - t0 < float(os.environ.get("WV2_RENDER_WAIT", "14")):
            p = _state(ci).split("#")
            if len(p) == 2 and p[0] == "complete" and p[1].isdigit() and int(p[1]) > 150:
                ok = True
                break
            time.sleep(0.7)
        if ok:
            return True
        log(tag, "blank page -> reload (%d)" % (k + 1))
        try:
            ci.cdp.send("Page.reload")
        except Exception:
            try:
                ci.cdp.ev("location.reload()")
            except Exception:
                pass
        time.sleep(2.5)
    return False


def detect_layout(ci):
    try:
        w = ci.cdp.ev("(()=>{const b=document.querySelector('button[aria-label=Month]');"
                      "return !!(b&&b.offsetWidth>5);})()")
        if w:
            return "wizard"
        c = ci.cdp.ev("(()=>{const s=document.getElementById('MonthDropdown');"
                      "return !!(s&&s.offsetWidth>5);})()")
        if c:
            return "classic"
    except Exception:
        pass
    return None


def stable_form(ci, tag, timeout=75):
    """Wait for the form AND require the layout to stay put (the SSR markup is the
    classic form; after hydration the SPA may swap to the wizard variant)."""
    time.sleep(2.0)
    t0 = time.time()
    cur = None
    since = 0.0
    while time.time() - t0 < timeout:
        l = detect_layout(ci)
        if l != cur:
            cur = l
            since = time.time()
        elif l and (time.time() - since) >= 3.5:
            return cur
        time.sleep(0.8)
    return cur


# ------------------------------------------------------- organic entry path
ORGANIC = os.environ.get("WV2_ORGANIC") == "1"
LAUNCH_URL = "https://www.roblox.com/" if ORGANIC else START_URL

SIGNIN_JS = ("(()=>{const es=[...document.querySelectorAll('a,button')];"
             "return es.find(x=>/^(sign\\s*in|log\\s*in)$/i.test((x.innerText||'').trim())"
             "&&x.offsetWidth>0)||null;})()")
CREATEONE_JS = ("(()=>{const es=[...document.querySelectorAll('a,button')];"
                "return es.find(x=>/create one|sign up/i.test((x.innerText||'').trim())"
                "&&x.offsetWidth>0)||null;})()")


def _click_retry(ci, js, max_wait=10.0):
    rs = getattr(time, "_sleep_real", time.sleep)
    t0 = time.time()
    while time.time() - t0 < max_wait:
        try:
            if A._click_expr(ci, js):
                return True
        except Exception:
            pass
        rs(0.3)
    return False


def organic_entry(ci, tag):
    """Home page -> long dwell -> Sign In -> Create one -> /createaccount form."""
    if os.environ.get("WV2_FAST") == "1":
        total = random.uniform(3, 6)
    else:
        total = random.uniform(45, 70)
    t0 = time.time()
    while time.time() - t0 < total:
        ci.move_to(random.uniform(60, 1200), random.uniform(60, 800))
        time.sleep(random.uniform(0.5, 1.6))
        r = random.random()
        if r < 0.25:
            ci.wheel(random.choice([-1, 1, -2, 2]))
        elif r > 0.96:
            time.sleep(random.uniform(1.5, 3.0))
    log(tag, "home dwell %.0fs" % (time.time() - t0))
    if not _click_retry(ci, SIGNIN_JS, float(os.environ.get("WV2_SIGNIN_WAIT", "12"))):
        try:
            dbg = ci.cdp.ev("JSON.stringify({u:location.href,n:(document.body?document.body.innerText:'').split(String.fromCharCode(10)).join(' | ').slice(0,260),l:document.body?document.body.innerHTML.length:0})")
        except Exception as e:
            dbg = "ERR %s" % e
        log(tag, "no Sign In button :: %s" % dbg)
        return False
    t0 = time.time()
    ok = False
    while time.time() - t0 < 25:
        try:
            if ci.cdp.ev("!!document.querySelector('input[type=password]')"):
                ok = True
                break
        except Exception:
            pass
        time.sleep(0.5)
    log(tag, "signin click -> login form=%s url=%s" % (ok, (ci.cdp.url() or "")[:80]))
    if not ok:
        return False
    time.sleep(random.uniform(1.0, 2.5))
    if not _click_retry(ci, CREATEONE_JS, float(os.environ.get("WV2_CREATEONE_WAIT", "10"))):
        log(tag, "no Create one link")
        return False
    t0 = time.time()
    while time.time() - t0 < 30:
        try:
            u = ci.cdp.url() or ""
            if "createaccount" in u or detect_layout(ci):
                break
        except Exception:
            pass
        time.sleep(0.6)
    log(tag, "createone click -> url=%s" % ((ci.cdp.url() or "")[:80]))
    return True


# --------------------------------------------------------------- one attempt
def attempt(idx, pi, proxies):
    tag = "cft%d" % idx
    prx = proxies[pi]
    ident = make_identity()
    profile = os.path.join(PROF_ROOT, tag)
    t0 = time.time()
    rec = {"tag": tag, "attempt": idx, "proxy_idx": pi,
           "proxy": "%s:%s" % (prx["host"], prx["port"]),
           "username": ident["username"], "password": ident["password"],
           "birthday": ident["birthday"], "ts": time.strftime("%Y-%m-%d %H:%M:%S")}
    log(tag, "start proxy#%d %s user=%s" % (pi + 1, rec["proxy"], ident["username"]))

    if os.path.isdir(profile):
        shutil.rmtree(profile, ignore_errors=True)
    os.makedirs(PROF_ROOT, exist_ok=True)
    free_port(CDP_PORT)
    free_port(RELAY_PORT)
    os.makedirs(LOG_DIR, exist_ok=True)

    rlog = open(os.path.join(LOG_DIR, tag + ".relay.log"), "w",
                encoding="utf-8", errors="replace")
    relay = subprocess.Popen([sys.executable, os.path.join(HERE, "authproxy.py"),
                              str(RELAY_PORT), "%s:%s" % (prx["host"], prx["port"]),
                              "%s:%s" % (prx["user"], prx["pw"])],
                             cwd=HERE, stdout=rlog, stderr=subprocess.STDOUT)
    time.sleep(0.8)

    before = set(chrome_windows())
    clog = open(os.path.join(LOG_DIR, tag + ".chrome.log"), "w",
                encoding="utf-8", errors="replace")
    proc = subprocess.Popen([CFT, "--user-data-dir=" + profile,
                             "--proxy-server=http://127.0.0.1:%d" % RELAY_PORT,
                             "--no-first-run", "--no-default-browser-check",
                             "--hide-crash-restore-bubble",
                             "--window-size=%d,%d" % (WIN_W, WIN_H),
                             "--window-position=0,0",
                             "--remote-debugging-port=%d" % CDP_PORT] + EXTRA_FLAGS +
                            [LAUNCH_URL], stdout=clog, stderr=subprocess.STDOUT)
    try:
        hwnd = wait_chrome(60, exclude=before)
        if not hwnd:
            rec["outcome"] = "no_window"
            return rec
        if not wait_port(CDP_PORT, 60):
            rec["outcome"] = "cdp_not_up"
            return rec
        ci = CFTInput(CDP_PORT, hwnd)
        try:
            ci.cdp.send("Network.enable")
            ci.cdp.send("Page.enable")
        except Exception:
            pass
        if ORGANIC:
            if not organic_entry(ci, tag):
                rec["outcome"] = "entry_fail"
                return rec
        if not ensure_rendered(ci, tag):
            rec["outcome"] = "not_rendered"
            return rec
        time.sleep(0.8)
        ci._calibrate()   # the CFT infobar appears after the first load -> header grew
        log(tag, "recalib dpr=%.2f hdr=%d" % (ci.dpr, ci.hdr))
        layout = stable_form(ci, tag)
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
            log(tag, "unknown_error -> rest %.0f s, press submit again (try %d)" %
                (rest, tries))
            time.sleep(rest)
            if not OA.resubmit(ci, tag):
                log(tag, "resubmit: no enabled submit button found")
                break
            res = A.await_result(ci, 60) or {}
        res["tries"] = tries
        rec.update(res)
        try:
            os.makedirs(OS_SHOTS, exist_ok=True)
            shot = os.path.join(OS_SHOTS, tag + ".png")
            ci.cdp.shot(shot)
            rec["shot"] = shot
        except Exception as e:
            rec["shot_err"] = repr(e)[:120]
        rec["scale"] = ci.scale
        rec["hdr"] = ci.hdr
        rec["fg_ok"] = bool(user32.GetForegroundWindow() == ci.hwnd)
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
            relay.wait(timeout=5)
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
        write_jsonl(rec)
        log(tag, "-> %s (%ss)" % (rec.get("outcome"), rec["elapsed"]))
    return rec


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--attempts", type=int, default=3)
    ap.add_argument("--first-proxy", type=int, default=0)
    a = ap.parse_args()
    os.makedirs(LOG_DIR, exist_ok=True)
    proxies = A.load_proxies()
    log("main", "CFT OS-level loop: attempts=%d proxies=%d port=%d win=%dx%d" %
        (a.attempts, len(proxies), CDP_PORT, WIN_W, WIN_H))
    for k in range(a.attempts):
        pi = (a.first_proxy + k) % len(proxies)
        attempt(k, pi, proxies)
    log("main", "ALL DONE")


if __name__ == "__main__":
    main()
