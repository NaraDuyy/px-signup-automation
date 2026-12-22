#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""wv2_auto.py - automatic Roblox signup loop for the WebView2 host (VM wv2-1).

Run inside the guest, in the interactive desktop session (scheduled task
`wv2auto`, created from Z:\\pw\\run_wv2auto.bat):

    python.exe Z:\\pw\\wv2_auto.py --workers 2 --attempts 5

Each worker owns one WebView2 host window (CDP 9225 / 9226, fingerprint seed
1 / 2).  One attempt:

  1. next proxy line from Z:\\pw\\proxies_wv2.txt
  2. fresh profile  C:\\Users\\ADMIN\\wv2prof\\w<worker>a<n>  (env WV2_PROXY=u:p@h:p)
  3. start  C:\\Users\\ADMIN\\wv2_<k>\\webview2_host.py   (620x460 window, 604x421 page)
  4. wait for the classic signup form (#MonthDropdown) and fill it with real
     CDP Input.* events from the human_input model (cdp_input.CDPInput):
       dwell -> Tab to Month/Day/Year selects, choose with ArrowDown -> Tab to
       username, type (typos allowed) -> Tab to password, type -> mouse click
       MaleButton -> mouse click signup-button
  5. sample page text + CDP Network for 45 s, screenshot, kill the host
     process tree, delete the profile, append one JSONL record.
"""
import argparse
import json
import math
import os
import random
import shutil
import subprocess
import sys
import threading
import time

HERE = r"Z:\pw"
if HERE not in sys.path:
    sys.path.insert(0, HERE)

from cdp_input import CDP, CDPInput  # noqa: E402

PY = sys.executable
LOG_DIR = r"Z:\logs\wv2auto"
JSONL_PATH = r"Z:\logs\wv2_auto.jsonl"
PROXY_FILE = os.path.join(HERE, "proxies_wv2.txt")
PROF_ROOT = r"C:\Users\ADMIN\wv2prof"
START_URL = "https://www.roblox.com/createaccount"
HOST_DIRS = [r"C:\Users\ADMIN\wv2_1", r"C:\Users\ADMIN\wv2_2"]
PORTS = [9225, 9226]
SEEDS = [1, 2]
VW, VH = 604, 421  # page viewport of the WebView2 host window

_LOCK = threading.Lock()


def now():
    return time.strftime("%H:%M:%S")


def log(tag, msg):
    print("[%s] [%s] %s" % (now(), tag, msg), flush=True)


def write_jsonl(rec):
    with _LOCK:
        os.makedirs(LOG_DIR, exist_ok=True)
        with open(JSONL_PATH, "a", encoding="utf-8") as f:
            f.write(json.dumps(rec, ensure_ascii=False) + "\n")


# --------------------------------------------------------------- identities
_WA = ["Kumo", "Mika", "Kira", "Sora", "Hana", "Rin", "Yuki", "Niji", "Tsuki",
       "Kaze", "Mori", "Umi", "Ame", "Hina", "Rei", "Aoi", "Nao", "Yui", "Emi",
       "Iro", "Ken", "Aki", "Momo", "Suzu", "Hoshi", "Riku", "Ena", "Kai",
       "Taro", "Yuna"]
_WB = ["Neko", "Kuma", "Sakura", "Hoshi", "Kaze", "Mori", "Umi", "Hana", "Rin",
       "Sora", "Yuki", "Niji", "Tsuki", "Ame", "Hina"]
_MON = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct",
        "Nov", "Dec"]
_MONF = ["January", "February", "March", "April", "May", "June", "July",
         "August", "September", "October", "November", "December"]
_PW1 = ["Maple", "Tiger", "Berry", "Cloud", "River", "Stone", "Violet",
        "Willow", "Sunset", "Planet", "Velvet", "Mango", "Comet", "Daisy",
        "Cedar", "Lemon", "Coral", "Frost"]
_PW2 = ["Tiger", "Berry", "Cloud", "River", "Stone", "Violet", "Willow",
        "Sunset", "Planet", "Velvet", "Mango", "Comet", "Daisy", "Cedar",
        "Coral", "Frost", "Maple"]
_PWSYM = ["#", "!", "@", "$", "%", "&", "*"]


def make_identity():
    u = "%s%s_%d" % (random.choice(_WA), random.choice(_WB),
                     random.randint(100, 9999))
    pw = "%s%s%s%d" % (random.choice(_PW1), random.choice(_PW2),
                       random.choice(_PWSYM), random.randint(10, 99))
    y = random.randint(1988, 2004)
    m = random.randint(1, 12)
    d = random.randint(1, 28)
    return {"username": u, "password": pw, "month": _MON[m - 1],
            "month_full": _MONF[m - 1], "day": "%02d" % d, "year": str(y),
            "birthday": "%04d-%02d-%02d" % (y, m, d)}


# --------------------------------------------------------------- CDP plumbing
class ECDP(CDP):
    """CDP client that also keeps a few events (Network / Page)."""

    KEEP = ("Network.responseReceived", "Network.loadingFailed",
            "Page.frameNavigated", "Page.javascriptDialogOpening")

    def __init__(self, port, match=None, timeout=30):
        CDP.__init__(self, port, match, timeout)
        self.events = []

    def send(self, method, **params):
        self.n += 1
        i = self.n
        self.ws.send(json.dumps({"id": i, "method": method, "params": params}))
        while True:
            m = json.loads(self.ws.recv())
            if m.get("id") == i:
                if "error" in m:
                    raise RuntimeError("%s: %s" % (method, m["error"]))
                return m.get("result") or {}
            if m.get("method") in self.KEEP and len(self.events) < 4000:
                self.events.append(m)


class AutoInput(CDPInput):
    """CDPInput with the event-keeping CDP client."""

    def __init__(self, port, match="roblox", timeout=40):
        self.cdp = ECDP(port, match, timeout)
        self.shift = False
        self.px = 0.0
        self.py = 0.0
        try:
            self.cdp.send("Emulation.setFocusEmulationEnabled", enabled=True)
        except Exception as e:
            log("cdp", "focus emu failed: %r" % (e,))


# --------------------------------------------------------------- DOM helpers
ACTIVE_JS = ("(document.activeElement && (document.activeElement.id || "
             "document.activeElement.tagName)) || ''")


def rect(ci, el_id):
    js = ("(()=>{const e=document.getElementById(%s); if(!e) return '';"
          "const r=e.getBoundingClientRect();"
          "return JSON.stringify([r.x,r.y,r.width,r.height,innerHeight,innerWidth,"
          "!!e.disabled]);})()") % json.dumps(el_id)
    s = ci.cdp.ev(js)
    if not s:
        return None
    x, y, w, h, ih, iw, dis = json.loads(s)
    return {"x": x, "y": y, "w": w, "h": h, "ih": ih, "iw": iw, "disabled": dis}


def _tab(ci):
    for t in ("rawKeyDown", "keyUp"):
        ci.cdp.send("Input.dispatchKeyEvent", type=t, key="Tab", code="Tab",
                    windowsVirtualKeyCode=9, nativeVirtualKeyCode=9)
    time.sleep(random.uniform(0.10, 0.28))


def tab_to(ci, target, max_tabs=24, tag=""):
    trail = []
    cur = ci.cdp.ev(ACTIVE_JS)
    trail.append(str(cur))
    for _ in range(max_tabs):
        if cur == target:
            return True
        _tab(ci)
        cur = ci.cdp.ev(ACTIVE_JS)
        trail.append(str(cur))
    if cur != target:
        log(tag, "tab trail(%s): %s" % (target, " > ".join(trail[:14])))
    return cur == target


def _arrow(ci, key):
    vk = {"ArrowDown": 40, "ArrowUp": 38}[key]
    for t in ("rawKeyDown", "keyUp"):
        ci.cdp.send("Input.dispatchKeyEvent", type=t, key=key, code=key,
                    windowsVirtualKeyCode=vk, nativeVirtualKeyCode=vk)
    time.sleep(random.uniform(0.07, 0.20))


def choose_select(ci, sel_id, want):
    raw = ci.cdp.ev(
        "JSON.stringify(Array.from(document.getElementById(%s).options)"
        ".map(o=>o.value))" % json.dumps(sel_id))
    vals = json.loads(raw) if raw else []
    if want not in vals:
        return False
    tgt = vals.index(want)
    cur = ci.cdp.ev("document.getElementById(%s).selectedIndex" % json.dumps(sel_id))
    if cur == tgt:
        return True
    key = "ArrowDown" if tgt > cur else "ArrowUp"
    for _ in range(abs(tgt - cur)):
        _arrow(ci, key)
    time.sleep(random.uniform(0.10, 0.30))
    return ci.cdp.ev(
        "document.getElementById(%s).value" % json.dumps(sel_id)) == want


def scroll_into_view(ci, el_id, tries=16):
    for _ in range(tries):
        r = rect(ci, el_id)
        if not r:
            return False
        if r["y"] >= 0 and r["y"] + r["h"] <= r["ih"] - 2:
            time.sleep(random.uniform(0.12, 0.35))
            return True
        down = (r["y"] + r["h"]) > (r["ih"] - 2)
        ci.wheel(-1 if down else 1)
    return False


def human_click(ci, x, y):
    """Click with the PlayGround humanlike numbers: 45% overshoot + correct,
    hover settle, gauss hold, +-1px release move."""
    dxn = x - ci.px
    dyn = y - ci.py
    d = math.hypot(dxn, dyn) or 1.0
    if random.random() < 0.45 and d > 20:
        over = random.uniform(6, 16)
        ci.move_to(x + dxn / d * over, y + dyn / d * over)
        time.sleep(random.uniform(0.06, 0.14))
    ci.move_to(x, y)
    time.sleep(random.uniform(0.09, 0.26))
    hold = max(0.055, min(0.18, random.gauss(0.095, 0.025)))
    ci.cdp.send("Input.dispatchMouseEvent", type="mousePressed", x=float(x),
                y=float(y), button="left", buttons=1, clickCount=1)
    time.sleep(hold * 0.55)
    jx = x + random.uniform(-1.0, 1.0)
    jy = y + random.uniform(-1.0, 1.0)
    ci.cdp.send("Input.dispatchMouseEvent", type="mouseMoved", x=float(jx),
                y=float(jy), button="left", buttons=1)
    time.sleep(hold * 0.45)
    ci.cdp.send("Input.dispatchMouseEvent", type="mouseReleased", x=float(jx),
                y=float(jy), button="left", buttons=0, clickCount=1)
    ci.px, ci.py = jx, jy
    time.sleep(random.uniform(0.05, 0.16))


def click_el(ci, el_id, scroll=True):
    if scroll and not scroll_into_view(ci, el_id):
        return False
    r = rect(ci, el_id)
    if not r:
        return False
    x = r["x"] + r["w"] * random.uniform(0.22, 0.78)
    y = r["y"] + r["h"] * random.uniform(0.28, 0.72)
    human_click(ci, x, y)
    return True


def neutral_click(ci):
    """Click a blank, non-interactive spot (sets the tab navigation start
    point, exactly like the verified probe: body click -> Tab -> MonthDropdown)."""
    js = ("(()=>{const pts=[[16,180],[20,300],[300,90],[30,60],[560,300]];"
          "for (const p of pts){const e=document.elementFromPoint(p[0],p[1]);"
          "if(!e) continue; const t=e.tagName;"
          "if(t==='A'||t==='BUTTON'||t==='INPUT'||t==='SELECT'||t==='LABEL') continue;"
          "return JSON.stringify([p[0],p[1],t]);} return '';})()")
    s = ci.cdp.ev(js)
    if not s:
        return False
    x, y, _tag = json.loads(s)
    human_click(ci, x + random.uniform(-2, 2), y + random.uniform(-2, 2))
    return True


def dwell(ci):
    """A few seconds of a human reading the page: idle pointer moves + wheel."""
    for _ in range(random.randint(3, 5)):
        x = random.uniform(70, VW - 70)
        y = random.uniform(60, VH - 50)
        ci.move_to(x, y)
        time.sleep(random.uniform(0.4, 1.4))
    if random.random() < 0.7:
        ci.wheel(random.choice([-1, -2]))
        time.sleep(random.uniform(0.5, 1.2))
        ci.wheel(random.choice([1, 2]))
        time.sleep(random.uniform(0.4, 0.9))


# --------------------------------------------------------------- outcome
def scan_net(ci):
    out, seen = [], set()
    for m in getattr(ci.cdp, "events", []):
        if m.get("method") != "Network.responseReceived":
            continue
        p = m.get("params", {})
        r = p.get("response", {})
        u = r.get("url", "")
        if not any(k in u.lower() for k in ("signup", "auth.roblox", "captcha",
                                            "challenge", "users.roblox")):
            continue
        hd = dict((str(k).lower(), str(v)) for k, v in (r.get("headers") or {}).items())
        key = (u.split("?")[0], r.get("status"))
        if key in seen:
            continue
        seen.add(key)
        out.append({"url": u[:180], "status": r.get("status"),
                    "challenge": hd.get("rblx-challenge-type", ""),
                    "meta": hd.get("rblx-challenge-metadata", "")[:160]})
    return out


def await_result(ci, timeout=45):
    t0 = time.time()
    urls = []
    while time.time() - t0 < timeout:
        try:
            url = ci.cdp.url() or ""
            txt = ci.cdp.ev("(document.body && document.body.innerText) || ''") or ""
        except Exception:
            url, txt = "", ""
        if url and (not urls or urls[-1] != url):
            urls.append(url)
        low = txt.lower()
        base = {"url": url, "urls": urls, "body": txt[:300], "net": scan_net(ci)}
        if "verify you" in low or "are you human" in low or "press and hold" in low:
            return dict(base, outcome="captcha")
        if "unknown error" in low:
            return dict(base, outcome="unknown_error")
        if "/home" in url.lower():
            return dict(base, outcome="home")
        time.sleep(0.7)
    return {"outcome": "timeout", "url": url, "urls": urls, "body": txt[:300],
            "net": scan_net(ci)}


def wait_form(ci, timeout=60):
    t0 = time.time()
    while time.time() - t0 < timeout:
        try:
            w = ci.cdp.ev("(()=>{const b=document.querySelector('button[aria-label=Month]');"
                          "return !!(b && b.offsetWidth>5);})()")
            if w:
                return "wizard"
            c = ci.cdp.ev("(()=>{const s=document.getElementById('MonthDropdown');"
                          "return !!(s && s.offsetWidth>5);})()")
            if c:
                return "classic"
        except Exception:
            pass
        time.sleep(0.8)
    return None


def wait_enabled(ci, el_id, timeout=5.0):
    t0 = time.time()
    while time.time() - t0 < timeout:
        r = rect(ci, el_id)
        if r and not r["disabled"]:
            return True
        time.sleep(0.25)
    return False


# --------------------------------------------------------------- journey
def journey(ci, ident, tag):
    layout = wait_form(ci, 60)
    if not layout:
        return {"outcome": "no_form"}
    log(tag, "layout=%s url=%s" % (layout, (ci.cdp.url() or "")[:90]))
    if layout == "wizard":
        return wizard_journey(ci, ident, tag)
    return classic_journey(ci, ident, tag)


def classic_journey(ci, ident, tag):
    dwell(ci)
    neutral_click(ci)
    time.sleep(random.uniform(0.3, 0.7))

    for sel, val in (("MonthDropdown", ident["month"]),
                     ("DayDropdown", ident["day"]),
                     ("YearDropdown", ident["year"])):
        if not tab_to(ci, sel, tag=tag):
            return {"outcome": "focus_fail_" + sel}
        time.sleep(random.uniform(0.15, 0.5))
        if not choose_select(ci, sel, val):
            return {"outcome": "select_fail_" + sel}
        time.sleep(random.uniform(0.15, 0.45))

    if not tab_to(ci, "signup-username", tag=tag):
        return {"outcome": "focus_fail_username"}
    time.sleep(random.uniform(0.4, 1.0))
    ci.type_human(ident["username"], style="normal", p_typo=0.05, max_typos=1)
    time.sleep(random.uniform(0.3, 0.9))

    if not tab_to(ci, "signup-password", tag=tag):
        return {"outcome": "focus_fail_password"}
    time.sleep(random.uniform(0.4, 1.0))
    ci.type_human(ident["password"], style="password", p_typo=0.06, max_typos=1)
    time.sleep(random.uniform(0.4, 1.0))

    if not scroll_into_view(ci, "MaleButton"):
        return {"outcome": "no_scroll_male"}
    time.sleep(random.uniform(0.3, 0.8))
    if not click_el(ci, "MaleButton", scroll=False):
        return {"outcome": "male_click_fail"}
    time.sleep(random.uniform(0.5, 1.2))

    en = wait_enabled(ci, "signup-button", 6.0)
    if not scroll_into_view(ci, "signup-button"):
        return {"outcome": "no_scroll_submit"}
    time.sleep(random.uniform(0.4, 1.0))
    if not click_el(ci, "signup-button", scroll=False):
        return {"outcome": "submit_click_fail"}
    res = await_result(ci)
    res["submit_enabled"] = en
    return res


# ---- wizard (v2 Create account) helpers ----
def _rect_of(ci, el_expr):
    js = ("(()=>{const e=(%s); if(!e) return ''; const r=e.getBoundingClientRect();"
          "return JSON.stringify([r.x,r.y,r.width,r.height,innerHeight,innerWidth,"
          "!!e.disabled]);})()") % el_expr
    s = ci.cdp.ev(js)
    if not s:
        return None
    x, y, w, h, ih, iw, dis = json.loads(s)
    return {"x": x, "y": y, "w": w, "h": h, "ih": ih, "iw": iw, "disabled": dis}


def _scroll_expr(ci, el_expr, tries=16):
    for _ in range(tries):
        r = _rect_of(ci, el_expr)
        if not r:
            return False
        if r["y"] >= 0 and r["y"] + r["h"] <= r["ih"] - 2:
            time.sleep(random.uniform(0.12, 0.35))
            return True
        ci.wheel(-1 if (r["y"] + r["h"]) > (r["ih"] - 2) else 1)
    return False


def _click_expr(ci, el_expr, scroll=True):
    if scroll and not _scroll_expr(ci, el_expr):
        return False
    r = _rect_of(ci, el_expr)
    if not r:
        return False
    human_click(ci, r["x"] + r["w"] * random.uniform(0.22, 0.78),
                r["y"] + r["h"] * random.uniform(0.28, 0.72))
    return True


HL_JS = "((document.querySelector('[data-highlighted]')||{}).textContent||'').trim()"

VIS_PW_JS = ("(()=>{const e=document.querySelector('input[type=password]'); if(!e) return 'noel';"
             "const r=e.getBoundingClientRect(); if(r.width<10||r.y<0||r.y>innerHeight) return 'off';"
             "const t=document.elementFromPoint(r.x+r.width/2, r.y+r.height/2);"
             "return (t===e|| (t&&t.closest&&t.closest('input[type=password]')===e))?'Y':'N';})()")


def _enter(ci):
    for t in ("rawKeyDown", "keyUp"):
        ci.cdp.send("Input.dispatchKeyEvent", type=t, key="Enter", code="Enter",
                    windowsVirtualKeyCode=13, nativeVirtualKeyCode=13)
    time.sleep(random.uniform(0.5, 0.9))


def wiz_pick(ci, label, want, tag=""):
    eb = "document.querySelector('button[aria-label=\"%s\"]')" % label
    if not _scroll_expr(ci, eb):
        return False
    r = _rect_of(ci, eb)
    if not r:
        return False
    human_click(ci, r["x"] + r["w"] * random.uniform(0.22, 0.78),
                r["y"] + r["h"] * random.uniform(0.28, 0.72))
    time.sleep(random.uniform(0.8, 1.3))
    hl = (ci.cdp.ev(HL_JS) or "").strip()
    n = 0
    while hl != want and n < 130:
        _arrow(ci, "ArrowDown")
        if os.environ.get("WV2_FAST") == "1":
            getattr(time, "_sleep_real", time.sleep)(0.04)
        hl = (ci.cdp.ev(HL_JS) or "").strip()
        n += 1
    if hl != want:
        log(tag, "wiz_pick %s: want=%r last=%r" % (label, want, hl))
        return False
    _enter(ci)
    txt = ci.cdp.ev("(document.querySelector('button[aria-label=\"%s\"]')||{})"
                    ".textContent||''" % label) or ""
    return want in txt


def wizard_journey(ci, ident, tag):
    dwell(ci)

    for label, want in (("Month", ident["month_full"]), ("Day", ident["day"]),
                        ("Year", ident["year"])):
        if not wiz_pick(ci, label, want, tag=tag):
            return {"outcome": "wiz_pick_fail_" + label}
        time.sleep(random.uniform(0.3, 0.8))

    e_un = "document.getElementById('signup-username')"
    if not _scroll_expr(ci, e_un):
        return {"outcome": "wiz_no_username"}
    r = _rect_of(ci, e_un)
    human_click(ci, r["x"] + r["w"] * random.uniform(0.25, 0.75),
                r["y"] + r["h"] * 0.5)
    time.sleep(random.uniform(0.8, 1.5))
    ci.type_human(ident["username"], style="normal", p_typo=0.05, max_typos=1,
                  initial_pause=(0.5, 1.3))
    time.sleep(random.uniform(0.8, 1.6))

    e_male = "[...document.querySelectorAll('button')].find(b=>b.textContent.trim()==='Male')"
    if not _click_expr(ci, e_male):
        return {"outcome": "wiz_no_male"}
    time.sleep(random.uniform(1.0, 1.8))

    e_cont = ("[...document.querySelectorAll('button[type=submit]')]"
              ".find(b=>/continue/i.test(b.textContent))")
    for _ in range(25):
        r = _rect_of(ci, e_cont)
        if r and not r["disabled"]:
            break
        time.sleep(0.3)
    if not _click_expr(ci, e_cont):
        return {"outcome": "wiz_no_continue"}
    log(tag, "continue clicked")
    time.sleep(random.uniform(2.5, 4.0))

    e_pw = "document.querySelector('input[type=password]')"
    e_add = ("[...document.querySelectorAll('button')]"
             ".find(b=>b.textContent.trim()==='Add password')")
    ready = False
    for _ in range(24):
        if (ci.cdp.ev(VIS_PW_JS) or "") == "Y":
            ready = True
            break
        time.sleep(0.5)
    if not ready:
        return {"outcome": "wiz_no_password_step"}
    log(tag, "password step visible")
    if not _scroll_expr(ci, e_pw):
        return {"outcome": "wiz_no_scroll_pw"}
    r = _rect_of(ci, e_pw)
    human_click(ci, r["x"] + r["w"] * random.uniform(0.25, 0.75), r["y"] + r["h"] * 0.5)
    time.sleep(random.uniform(0.8, 1.5))
    ci.type_human(ident["password"], style="password", p_typo=0.06, max_typos=1,
                  initial_pause=(0.5, 1.3))
    time.sleep(random.uniform(0.8, 1.5))

    for _ in range(25):
        r = _rect_of(ci, e_add)
        if r and not r["disabled"]:
            break
        time.sleep(0.3)
    if not _scroll_expr(ci, e_add):
        return {"outcome": "wiz_no_scroll_addpw"}
    time.sleep(random.uniform(0.4, 0.9))
    if not _click_expr(ci, e_add, scroll=False):
        return {"outcome": "wiz_addpw_click_fail"}
    res = await_result(ci)

    tries = 1
    while res.get("outcome") == "unknown_error" and tries < 3:
        tries += 1
        log(tag, "unknown_error, retry Add password %d" % tries)
        time.sleep(random.uniform(12, 20))
        r = _rect_of(ci, e_add)
        if not r or r["disabled"]:
            break
        if not _click_expr(ci, e_add):
            break
        res = await_result(ci)
    res["tries"] = tries
    return res


# --------------------------------------------------------------- process mgmt
def kill_tree(pid):
    try:
        subprocess.run(["taskkill", "/PID", str(pid), "/T", "/F"],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                       timeout=20)
    except Exception:
        pass


def free_port(port):
    """kill a leftover listener on 127.0.0.1:<port> from a dead run"""
    try:
        out = subprocess.run(["netstat", "-ano"], capture_output=True,
                             text=True, timeout=20).stdout
    except Exception:
        return
    for line in out.splitlines():
        parts = line.split()
        if len(parts) >= 5 and parts[0].upper() == "TCP" and \
                parts[1].endswith(":%d" % port) and parts[3] == "LISTENING":
            pid = parts[4]
            if pid.isdigit() and int(pid) != os.getpid():
                kill_tree(int(pid))


def wait_port(port, timeout=60):
    import urllib.request
    t0 = time.time()
    while time.time() - t0 < timeout:
        try:
            with urllib.request.urlopen("http://127.0.0.1:%d/json/version" % port,
                                        timeout=3) as r:
                r.read(64)
                return True
        except Exception:
            time.sleep(0.7)
    return False


def load_proxies():
    out = []
    with open(PROXY_FILE, encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            parts = line.split(":")
            if len(parts) != 4:
                continue
            out.append({"host": parts[0], "port": parts[1], "user": parts[2],
                        "pw": parts[3]})
    return out


# --------------------------------------------------------------- worker
class Worker(threading.Thread):
    def __init__(self, wid, port, host_dir, seed, proxies, order):
        threading.Thread.__init__(self)
        self.daemon = True
        self.wid = wid
        self.port = port
        self.host_dir = host_dir
        self.seed = seed
        self.proxies = proxies
        self.order = order
        self.tag = "w%d" % wid

    def run(self):
        for n, pi in enumerate(self.order):
            try:
                self.attempt(n, pi)
            except Exception as e:
                log(self.tag, "attempt %d crashed: %r" % (n, e))

    def attempt(self, n, pi):
        tag = "%sa%d" % (self.tag, n)
        prx = self.proxies[pi]
        ident = make_identity()
        profile = os.path.join(PROF_ROOT, tag)
        t_start = time.time()
        rec = {"tag": tag, "worker": self.wid, "attempt": n, "proxy_idx": pi,
               "proxy": "%s:%s" % (prx["host"], prx["port"]),
               "username": ident["username"], "password": ident["password"],
               "birthday": ident["birthday"], "ts": time.strftime("%Y-%m-%d %H:%M:%S")}
        log(tag, "start proxy#%d %s user=%s" % (pi + 1, rec["proxy"], ident["username"]))

        if os.path.isdir(profile):
            shutil.rmtree(profile, ignore_errors=True)
        free_port(self.port)

        env = os.environ.copy()
        env.update({
            "WV2_PORT": str(self.port),
            "WV2_PROFILE": profile,
            "WV2_SEED": str(self.seed),
            "WV2_START_URL": START_URL,
            "WV2_PROXY": "%s:%s@%s:%s" % (prx["user"], prx["pw"], prx["host"], prx["port"]),
            "PYTHONUNBUFFERED": "1",
            "PYTHONIOENCODING": "utf-8",
        })
        os.makedirs(LOG_DIR, exist_ok=True)
        hlog = open(os.path.join(LOG_DIR, tag + ".host.log"), "w",
                    encoding="utf-8", errors="replace")
        proc = subprocess.Popen([PY, "webview2_host.py"], cwd=self.host_dir,
                                env=env, stdout=hlog, stderr=subprocess.STDOUT)
        try:
            if not wait_port(self.port, 60):
                rec["outcome"] = "host_not_up"
                return rec
            ci = AutoInput(self.port, match="roblox", timeout=40)
            try:
                ci.cdp.send("Network.enable")
                ci.cdp.send("Page.enable")
            except Exception:
                pass
            res = journey(ci, ident, tag)
            rec.update(res or {})
            try:
                shot = os.path.join(LOG_DIR, tag + ".png")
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
                hlog.close()
            except Exception:
                pass
            time.sleep(1.0)
            shutil.rmtree(profile, ignore_errors=True)
            rec["elapsed"] = round(time.time() - t_start, 1)
            write_jsonl(rec)
            log(tag, "-> %s (%ss)" % (rec.get("outcome"), rec["elapsed"]))
        return rec


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--workers", type=int, default=2)
    ap.add_argument("--attempts", type=int, default=5)
    ap.add_argument("--first-proxy", type=int, default=0)
    a = ap.parse_args()
    os.makedirs(LOG_DIR, exist_ok=True)
    proxies = load_proxies()
    log("main", "proxies=%d workers=%d attempts/worker=%d" %
        (len(proxies), a.workers, a.attempts))
    threads = []
    for w in range(a.workers):
        order = [(a.first_proxy + w + n * a.workers) % len(proxies)
                 for n in range(a.attempts)]
        t = Worker(w, PORTS[w], HOST_DIRS[w], SEEDS[w], proxies, order)
        t.start()
        threads.append(t)
    for t in threads:
        t.join()
    log("main", "ALL DONE")


if __name__ == "__main__":
    main()
