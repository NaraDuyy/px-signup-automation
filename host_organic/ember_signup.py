#!/usr/bin/env python3
"""ember_signup.py — sign up on the local Emberwake (PlayGround) site with the
human_input / cdp_input model, then read the server-side verdict from /admin.

Env: EMBER_BASE, EMBER_ADMIN_TOKEN, EMBER_CDP, EMBER_PROF, EMBER_SHOT, EMBER_TAG.
"""
import http.cookiejar
import json
import math
import os
import random
import shutil
import subprocess
import sys
import time
import urllib.request

sys.path.insert(0, r"C:\Users\ADMIN\rbxwv2")
from cdp_input import CDPInput  # noqa: E402

CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
BASE = os.environ.get("EMBER_BASE", "http://127.0.0.1:3000")
ADMIN_TOKEN = os.environ.get("EMBER_ADMIN_TOKEN", "emberwake-local-admin-token")
PORT = int(os.environ.get("EMBER_CDP", "9501"))
PROF = os.environ.get("EMBER_PROF", r"C:\Users\ADMIN\rbxwv2\ember_prof")
SHOT = os.environ.get("EMBER_SHOT", r"C:\Users\ADMIN\rbxwv2\ember_last.png")

SYL = ['ka', 'ren', 'thor', 'mi', 'la', 'vas', 'dor', 'el', 'ny', 'ra', 'fen',
       'gor', 'sil', 've', 'tar', 'os', 'lin', 'dra', 'mor', 'ae', 'bri', 'cal',
       'dun', 'eri', 'fal', 'hal', 'isk', 'jor']
WORDS = ['amber', 'birch', 'copper', 'dusk', 'ember', 'frost', 'grove', 'harbor',
         'iris', 'juniper', 'kestrel', 'lantern', 'meadow', 'north', 'orchid',
         'pebble', 'quarry', 'river', 'slate', 'thistle']


def log(*a):
    print(time.strftime("[%H:%M:%S]"), *a, flush=True)


def hero_name():
    n = random.randint(7, 12)
    s = ""
    while len(s) < n:
        s += random.choice(SYL)
    s = s[:n]
    return s[0].upper() + s[1:]


def passphrase():
    return "%s-%s-%s-%d" % (random.choice(WORDS), random.choice(WORDS),
                            random.choice(WORDS), random.randint(10, 99))


def rect_of(ci, sel):
    js = ("JSON.stringify((()=>{const e=document.querySelector(%s);if(!e)return '';"
          "const r=e.getBoundingClientRect();"
          "return [r.x,r.y,r.width,r.height,innerWidth,innerHeight];})())") % json.dumps(sel)
    s = ci.cdp.ev(js)
    return json.loads(s) if s else None


def human_click(ci, x, y):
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
    ci.cdp.send("Input.dispatchMouseEvent", type="mousePressed", x=float(x), y=float(y),
                button="left", buttons=1, clickCount=1)
    time.sleep(hold * 0.55)
    jx = x + random.uniform(-1.0, 1.0)
    jy = y + random.uniform(-1.0, 1.0)
    ci.cdp.send("Input.dispatchMouseEvent", type="mouseMoved", x=float(jx), y=float(jy),
                button="left", buttons=1)
    time.sleep(hold * 0.45)
    ci.cdp.send("Input.dispatchMouseEvent", type="mouseReleased", x=float(jx), y=float(jy),
                button="left", buttons=0, clickCount=1)
    ci.px, ci.py = jx, jy
    time.sleep(random.uniform(0.05, 0.16))


def click_sel(ci, sel, label=""):
    """Wheel-scroll until the element is inside the viewport, then sample a
    point inside its box and human_click it."""
    for _ in range(10):
        r = rect_of(ci, sel)
        if not r:
            log("no element", sel)
            return False
        x, y, w, h, iw, ih = r
        if y >= 0 and y + h <= ih - 2 and x >= 0 and x + w <= iw:
            break
        notches = -int((y - ih * 0.4) / 110) or -1
        ci.wheel(notches)
        time.sleep(random.uniform(0.15, 0.35))
    r = rect_of(ci, sel)
    if not r:
        return False
    x, y, w, h, iw, ih = r
    px = x + w * random.uniform(0.22, 0.78)
    py = y + h * random.uniform(0.28, 0.72)
    human_click(ci, px, py)
    log("click %s at (%d,%d) box=(%d,%d,%d,%d)" % (label or sel, px, py, x, y, w, h))
    return True


def txt_of(ci, sel):
    return ci.cdp.ev("(()=>{const e=document.querySelector(%s);return e?e.innerText:'';})()"
                     % json.dumps(sel)) or ""


def launch():
    if os.path.isdir(PROF):
        shutil.rmtree(PROF, ignore_errors=True)
    args = [CHROME, "--remote-debugging-port=%d" % PORT, "--user-data-dir=%s" % PROF,
            "--no-first-run", "--no-default-browser-check",
            "--disable-search-engine-choice-screen", "--window-size=1280,900",
            "--window-position=40,40", "--disable-blink-features=AutomationControlled",
            BASE]
    return subprocess.Popen(args)


def admin_api():
    cj = http.cookiejar.CookieJar()
    op = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cj))

    def call(path, body=None):
        data = None if body is None else json.dumps(body).encode()
        req = urllib.request.Request(BASE + path, data=data,
                                     headers={"Content-Type": "application/json",
                                              "Origin": BASE, "Referer": BASE + "/admin"})
        return json.loads(op.open(req, timeout=20).read())

    call("/admin/login", {"token": ADMIN_TOKEN})
    lst = call("/admin/api/attempts?limit=5")["attempts"]
    log("attempts (newest first):")
    for a in lst:
        log("  %s %s outcome=%s verdict=%s score=%s hard=%s reasons=%d user=%s" % (
            a["id"], time.strftime("%H:%M:%S", time.localtime(a["ts"] / 1000.0)),
            a["outcome"], a["verdict"], a["score"], a["hard"], a["reasonCount"], a["username"]))
    if not lst:
        return
    det = call("/admin/api/attempt?id=" + lst[0]["id"])
    log("NEWEST attempt:", det["id"], "verdict:", det["verdict"], "score:", det["score"],
        "hard:", det["hard"], "outcome:", det["outcome"], "elapsed_ms:", det["elapsed"])
    for r in det.get("reasons", []):
        log("   reason:", json.dumps(r)[:220])
    det_detail = det.get("detail") or {}
    for k in ("kind", "reasons", "env"):
        pass
    open(r"C:\Users\ADMIN\rbxwv2\ember_attempt.json", "w", encoding="utf-8").write(
        json.dumps(det, indent=1)[:400000])


def main():
    proc = launch()
    ci = None
    rc = 0
    try:
        ci = CDPInput(PORT, match="127.0.0.1:3000", timeout=60)
        ok = False
        t0 = time.time()
        while time.time() - t0 < 30:
            try:
                ok = bool(ci.cdp.ev("(()=>{const e=document.getElementById('f-username');"
                                    "return !!e && document.readyState==='complete';})()"))
            except Exception:
                ok = False
            if ok:
                break
            time.sleep(0.4)
        log("form ready:", ok, "url:", ci.cdp.url())
        if not ok:
            print(ci.cdp.ev("(document.body?document.body.innerText:'').slice(0,400)"))
            return 1

        vp = ci.cdp.ev("innerWidth+'x'+innerHeight")
        log("viewport:", vp)

        ci.px = random.uniform(300, 1000)   # the pointer was already on the page
        ci.py = random.uniform(150, 500)
        time.sleep(random.uniform(1.2, 2.2))                    # read the page
        for _ in range(random.randint(1, 2)):                   # wander
            ci.move_to(random.uniform(150, 900), random.uniform(150, 600))
            time.sleep(random.uniform(0.2, 0.7))

        uname, pwd = hero_name(), passphrase()
        log("identity:", uname, "/", pwd)

        click_sel(ci, "#f-username", "username")
        time.sleep(random.uniform(0.25, 0.6))
        ci.type_human(uname, p_typo=0.08)
        time.sleep(random.uniform(0.4, 0.9))

        click_sel(ci, "#f-password", "password")
        time.sleep(random.uniform(0.25, 0.5))
        ci.type_human(pwd, style="password")
        time.sleep(random.uniform(0.3, 0.7))

        ci.press_key(9); time.sleep(random.uniform(0.18, 0.32))   # Tab -> Show
        ci.press_key(9); time.sleep(random.uniform(0.35, 0.7))    # Tab -> month
        ci.type_human("may", initial_pause=None)
        time.sleep(random.uniform(0.25, 0.5))
        ci.press_key(9); time.sleep(random.uniform(0.3, 0.6))     # -> day
        ci.type_human("14", initial_pause=None)
        time.sleep(random.uniform(0.25, 0.5))
        ci.press_key(9); time.sleep(random.uniform(0.3, 0.6))     # -> year
        ci.type_human("1996", initial_pause=None)
        time.sleep(random.uniform(0.5, 1.0))

        st = ci.cdp.ev("JSON.stringify({m:document.getElementById('f-bmonth').value,"
                       "d:document.getElementById('f-bday').value,"
                       "y:document.getElementById('f-byear').value,"
                       "a:(document.activeElement||{}).id||''})")
        log("dob state:", st)

        click_sel(ci, "#g-male + span", "male")
        time.sleep(random.uniform(0.6, 1.3))

        click_sel(ci, "#submit", "submit")
        t0 = time.time()
        done = None
        while time.time() - t0 < 40:
            s = ci.cdp.ev("JSON.stringify({w:!document.getElementById('welcome').hidden,"
                          "e:((document.getElementById('form-error')||{}).innerText||'').trim(),"
                          "busy:((document.getElementById('submit')||{}).disabled)||false})")
            try:
                d = json.loads(s)
            except Exception:
                d = None
            if d and (d["w"] or d["e"]):
                done = d
                break
            time.sleep(0.5)
        log("after submit:", done, "took %.1fs" % (time.time() - t0))
        log("page text:", txt_of(ci, "body")[-300:].replace("\n", " | ")[:300])
        rc = 0 if (done and done.get("w")) else 2
    except Exception as e:
        log("ERR", repr(e))
        rc = 1
    finally:
        if ci is not None:
            try:
                ci.cdp.shot(SHOT)
                log("shot", SHOT)
            except Exception as e:
                log("shot fail", repr(e))
        try:
            subprocess.call(["taskkill", "/PID", str(proc.pid), "/T", "/F"],
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        except Exception:
            pass
        shutil.rmtree(PROF, ignore_errors=True)
        try:
            admin_api()
        except Exception as e:
            log("admin api fail", repr(e))
    return rc


if __name__ == "__main__":
    sys.exit(main())
