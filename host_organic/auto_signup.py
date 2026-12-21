#!/usr/bin/env python3
"""auto_signup.py — fully automatic CDP Roblox signup, one account per proxy exit IP.

For each proxy line in proxies_wv2.txt (up to 10):
  * start authproxy.py relay on 8920+i forwarding to that proxy
  * launch a fresh Chrome profile bound to that relay (own exit IP), CDP 9340+i
  * drive the whole human journey via CDP Input.* (cdp_input.CDPInput):
      landing dwell -> Sign in -> create-account link -> wizard (Month/Day/Year,
      username, gender, Continue) -> password -> Add password -> wait for /home
    on "Sorry! An unknown error occurred" the button is retried a couple of times
  * close the browser, stop the relay, log the result
Output: auto_results.jsonl (+ auto/autoXX_*.png screenshots), auto_run.log
"""
import json
import os
import random
import shutil
import socket
import subprocess
import sys
import time
import urllib.request

sys.path.insert(0, r"C:\Users\ADMIN\rbxwv2")
from cdp_input import CDPInput  # noqa: E402

CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
REPO = r"C:\Users\ADMIN\Desktop\roblox-account-checker"
PROXY_FILE = os.path.join(REPO, "proxies_wv2.txt")
WORK = r"C:\Users\ADMIN\rbxwv2\auto"
OUT = r"C:\Users\ADMIN\rbxwv2\auto_results.jsonl"
LOG = r"C:\Users\ADMIN\rbxwv2\auto_run.log"
BASE_RELAY = 8920
BASE_CDP = 9340
DIRECT = os.environ.get("DIRECT", "0") == "1"

NAMES = ["KumoNeko_3141", "HoshiNeko_2580", "YumeNeko_1618", "NijiNeko_4242",
         "TsukiNeko_5151", "KazeNeko_2718", "MoriNeko_3344", "UmiNeko_6180",
         "AmeNeko_1729", "HinaNeko_2025"]
WORDS1 = ["Sunny", "Peach", "Mango", "Cloud", "River", "Maple", "Mochi", "Berry", "Coral", "Amber"]
WORDS2 = ["Soda", "Biscuit", "Latte", "Comet", "Pebble", "Blanket", "Lantern", "Panda", "Donut", "Cactus"]


def log(msg):
    line = time.strftime("%H:%M:%S ") + msg
    print(line, flush=True)
    with open(LOG, "a", encoding="utf-8") as f:
        f.write(line + "\n")


def load_proxies():
    out = []
    with open(PROXY_FILE) as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            parts = line.split(":")
            if len(parts) == 4:
                out.append(parts)
    return out


def wait_port(port, timeout=15):
    t = time.time()
    while time.time() - t < timeout:
        s = socket.socket()
        s.settimeout(0.4)
        try:
            s.connect(("127.0.0.1", port))
            s.close()
            return True
        except OSError:
            s.close()
            time.sleep(0.3)
    return False


def start_relay(listen_port, host, port, user, pw):
    p = subprocess.Popen([sys.executable, os.path.join(REPO, "authproxy.py"),
                          str(listen_port), "%s:%s" % (host, port), "%s:%s" % (user, pw)],
                         cwd=REPO, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    if not wait_port(listen_port):
        raise RuntimeError("relay %d failed to start" % listen_port)
    return p


def exit_ip(relay_port, timeout=20):
    op = urllib.request.build_opener(urllib.request.ProxyHandler(
        {"http": "http://127.0.0.1:%d" % relay_port, "https": "http://127.0.0.1:%d" % relay_port}))
    r = op.open("https://api.ipify.org", timeout=timeout)
    return r.read().decode().strip()


def launch_chrome(idx, relay_port, cdp_port):
    prof = os.path.join(WORK, "auto%02d" % idx)
    if os.path.exists(prof):
        shutil.rmtree(prof, ignore_errors=True)
    p = subprocess.Popen([CHROME, "--user-data-dir=%s" % prof,
                          "--proxy-server=127.0.0.1:%d" % relay_port,
                          "--remote-debugging-port=%d" % cdp_port,
                          "--no-first-run", "--no-default-browser-check",
                          "--hide-crash-restore-bubble", "--window-size=1280,900",
                          "https://www.roblox.com/"])
    return p, prof


def close_browser(cdp_port):
    try:
        v = json.load(urllib.request.urlopen("http://127.0.0.1:%d/json/version" % cdp_port, timeout=5))
        import websocket
        ws = websocket.create_connection(v["webSocketDebuggerUrl"], timeout=5, suppress_origin=True)
        ws.send(json.dumps({"id": 1, "method": "Browser.close"}))
        time.sleep(1.0)
        ws.close()
    except Exception as e:
        log("close_browser %d: %s" % (cdp_port, e))


# ---------------- page helpers (read-only probes) ----------------
JS_LINK = ("(()=>{const a=[...document.querySelectorAll('a,button')].filter(x=>/create one|sign up/i.test((x.textContent||'').trim()));"
           "for(const x of a){const r=x.getBoundingClientRect();"
           "if(r.width>0&&r.height>0&&r.top>=0&&r.bottom<=innerHeight) return JSON.stringify([x.textContent.trim(), Math.round(r.x+r.width/2), Math.round(r.y+r.height/2)]);}"
           "return '';})()")
JS_LINKS = ("(()=>{const a=[...document.querySelectorAll('a,button')].filter(x=>/create one|sign up/i.test((x.textContent||'').trim()));"
            "const out=[]; for(const x of a){const r=x.getBoundingClientRect();"
            "if(r.width>0&&r.height>0&&r.top>=0&&r.bottom<=innerHeight) out.push([x.textContent.trim(), Math.round(r.x+r.width/2), Math.round(r.y+r.height/2)]);}"
            "return JSON.stringify(out);})()")
JS_SIGNIN = ("(()=>{const l=[...document.querySelectorAll('a,button')].filter(x=>/^\\s*(sign in|log in)\\s*$/i.test(x.textContent||''));"
             "for(const x of l){const r=x.getBoundingClientRect(); if(r.width>0&&r.height>0&&r.top>=0&&r.bottom<=innerHeight) return JSON.stringify([x.textContent.trim(), Math.round(r.x+r.width/2), Math.round(r.y+r.height/2)]);}"
             "return '';})()")


def ensure_rendered(ci, tries=4, need=200):
    """Wait until the page really rendered; reload if the bundle load failed (blank page)."""
    for i in range(tries):
        t = time.time()
        while time.time() - t < 25:
            try:
                if (ci.cdp.ev("document.readyState") == "complete"
                        and len(ci.cdp.ev("document.body.innerText") or "") >= need):
                    time.sleep(1.5)
                    return True
            except Exception:
                pass
            time.sleep(1.0)
        try:
            ci.cdp.send("Page.reload")
        except Exception:
            pass
        time.sleep(2)
    return False


def opt_js(name):
    return ("(()=>{const want=%s;const els=[...document.querySelectorAll('span.foundation-web-menu-item-title')];"
            "for(const e of els){if(e.textContent.trim()===want){const r=e.getBoundingClientRect();"
            "return JSON.stringify([Math.round(r.x+r.width/2),Math.round(r.y+r.height/2),Math.round(r.top),Math.round(r.bottom)]);}}"
            "return '';})()" % json.dumps(name))


def btn_js(label):
    return ("(()=>{const b=document.querySelector('button[aria-label=\"%s\"]'); if(!b) return '';"
            "const r=b.getBoundingClientRect(); return JSON.stringify([Math.round(r.x+r.width/2),Math.round(r.y+r.height/2)]);})()" % label)


JS_PW = ("(()=>{const e=document.querySelector('input[type=password]'); if(!e) return '';"
         "const r=e.getBoundingClientRect(); return JSON.stringify([Math.round(r.x+r.width/2),Math.round(r.y+r.height/2)]);})()")
JS_UN = ("(()=>{const e=document.querySelector('input[name=\"signup-username\"],input[id=\"signup-username\"],input[aria-label=\"signup-username\"]');"
         "if(!e) return ''; const r=e.getBoundingClientRect(); return JSON.stringify([Math.round(r.x+r.width/2),Math.round(r.y+r.height/2)]);})()")
JS_ADDPW = ("(()=>{const b=[...document.querySelectorAll('button')].find(x=>x.textContent.trim()==='Add password');"
            "if(!b) return ''; const r=b.getBoundingClientRect(); return JSON.stringify([Math.round(r.x+r.width/2),Math.round(r.y+r.height/2),!!b.disabled]);})()")
JS_MALE = ("(()=>{const b=[...document.querySelectorAll('button')].find(x=>x.textContent.trim()==='Male');"
           "if(!b) return ''; const r=b.getBoundingClientRect(); return JSON.stringify([Math.round(r.x+r.width/2),Math.round(r.y+r.height/2)]);})()")
JS_CONT = ("(()=>{const b=[...document.querySelectorAll('button[type=submit]')].find(x=>/continue/i.test(x.textContent));"
           "if(!b) return ''; const r=b.getBoundingClientRect(); return JSON.stringify([Math.round(r.x+r.width/2),Math.round(r.y+r.height/2)]);})()")


def body_text(ci, n=500):
    try:
        return (ci.cdp.ev("document.body.innerText.slice(0,%d)" % n) or "")
    except Exception:
        return ""


def url(ci):
    try:
        return ci.cdp.url()
    except Exception:
        return ""


def wait_url(ci, sub, timeout=15, step=0.4):
    t = time.time()
    while time.time() - t < timeout:
        if sub in url(ci):
            return True
        time.sleep(step)
    return False


def outcome(ci):
    u = url(ci)
    if "CreateAccount" not in u and "roblox.com" in u:
        return "ok"
    t = (body_text(ci, 4000) or "").lower()
    if "verify you're human" in t or "press and hold" in t:
        return "captcha"
    try:
        fr = (ci.cdp.ev("[...document.querySelectorAll('iframe')].map(f=>f.src||'').join(' ')") or "").lower()
        if "px" in fr and ("captcha" in fr or "px-cdn" in fr or "pxch" in fr or "perimeterx" in fr):
            return "captcha"
    except Exception:
        pass
    if "unknown error" in t:
        return "unknown_error"
    return "pending"


# ---------------- the journey ----------------
def pick_option(ci, label, target, pre_wheel=0, pre_xy=(600, 500)):
    b = ci.cdp.ev(btn_js(label))
    if not b:
        return False
    x, y = json.loads(b)[:2]
    ci.click_at(x, y)
    time.sleep(random.uniform(0.9, 1.5))
    if pre_wheel:
        ci.move_to(pre_xy[0], pre_xy[1])
        time.sleep(0.3)
        ci.wheel(-pre_wheel)
        time.sleep(random.uniform(0.6, 1.0))
    for _ in range(10):
        s = ci.cdp.ev(opt_js(target))
        if s:
            x, y, top, bot = json.loads(s)
            if 40 < y < 760:
                ci.click_at(x, y)
                time.sleep(random.uniform(1.2, 1.9))
                return True
            ci.move_to(min(max(x, 480), 780), 400)
            time.sleep(0.2)
            ci.wheel(-1 if y >= 760 else 1)
            time.sleep(0.5)
        else:
            time.sleep(0.4)
    return False


def attempt(idx, proxy, username, password):
    relay_port = BASE_RELAY + idx
    cdp_port = BASE_CDP + idx
    res = {"idx": idx, "username": username, "ts": time.strftime("%H:%M:%S"),
           "proxy_host": proxy[0], "proxy_port": proxy[1], "stage": "start", "outcome": None}
    relay = None
    try:
        relay = start_relay(relay_port, *proxy)
        ip = exit_ip(relay_port)
        res["exit_ip"] = ip
        log("[%d] relay %d up, exit ip %s" % (idx, relay_port, ip))
    except Exception as e:
        res["stage"] = "relay"
        res["err"] = str(e)
        log("[%d] relay/exit_ip failed: %s" % (idx, e))
        return res

    proc, prof = launch_chrome(idx, relay_port, cdp_port)
    ci = None
    try:
        ci = CDPInput(cdp_port, match="roblox")
        log("[%d] connected %s" % (idx, url(ci)[:60]))
        ensure_rendered(ci)
        ci.cdp.shot(os.path.join(WORK, "auto%02d_home.png" % idx))

        got = False
        if DIRECT:
            # ---- instant: straight to the create-account page ----
            ci.cdp.send("Page.navigate", url="https://www.roblox.com/CreateAccount")
            got = wait_url(ci, "CreateAccount", 25)
            log("[%d] direct CreateAccount -> %s" % (idx, url(ci)[:70]))
            time.sleep(random.uniform(1.5, 2.5))
            ensure_rendered(ci, tries=2)
        else:
            # ---- landing dwell (same model as organic) ----
            t0 = time.time()
            end = t0 + random.uniform(46, 66)
            scrolled = False
            while time.time() < end:
                ci.move_to(random.randint(160, 1000), random.randint(120, 620))
                time.sleep(random.uniform(1.1, 4.2))
                if not scrolled and time.time() > t0 + 26:
                    ci.wheel(-2)
                    time.sleep(random.uniform(1.5, 3.0))
                    ci.wheel(2)
                    scrolled = True
                    time.sleep(random.uniform(0.8, 1.8))
            res["stage"] = "dwell_done"
            log("[%d] dwell done (%s)" % (idx, url(ci)[:60]))

            # ---- Sign in ----
            ci.move_to(random.randint(900, 1050), random.randint(200, 320))
            time.sleep(random.uniform(0.3, 0.6))
            sx, sy = 1125, 44
            s = ci.cdp.ev(JS_SIGNIN)
            if s:
                _, sx, sy = json.loads(s)
                log("[%d] Sign in link at %d,%d" % (idx, sx, sy))
            ci.click_at(sx, sy)
            if not wait_url(ci, "/login", 20):
                res["stage"] = "login_nav"
                res["outcome"] = "no_login_page"
                log("[%d] no /login (url %s)" % (idx, url(ci)[:70]))
                return res
            time.sleep(random.uniform(2.0, 3.5))
            ensure_rendered(ci, tries=2)
            ci.cdp.shot(os.path.join(WORK, "auto%02d_login.png" % idx))

            # ---- create-account link ----
            for _try in range(3):
                ss = ci.cdp.ev(JS_LINKS)
                cands = json.loads(ss) if ss else []
                if cands:
                    cands.sort(key=lambda c: (0 if "create one" in c[0].lower() else 1, c[2]))
                    name, x, y = cands[0]
                    log("[%d] clicking link %r at %d,%d" % (idx, name, x, y))
                    ci.click_at(x, y)
                    got = wait_url(ci, "CreateAccount", 10)
                if got:
                    break
                time.sleep(2)
        if not got:
            res["stage"] = "create_link"
            res["outcome"] = "no_create_page"
            log("[%d] no CreateAccount (url %s)" % (idx, url(ci)[:70]))
            return res
        time.sleep(3.5)
        ensure_rendered(ci, tries=2)
        ci.cdp.shot(os.path.join(WORK, "auto%02d_wizard.png" % idx))
        head = ci.cdp.ev("(()=>{const h=document.querySelector('h1,h2'); return h?h.textContent.trim():''})()") or ""
        has_wiz = ci.cdp.ev("!!document.querySelector('button[aria-label=Month]')")
        layout = "wizard" if has_wiz else ("classic" if "SIGN UP" in head.upper() else "unknown")
        res["layout"] = layout
        log("[%d] layout=%s head=%r" % (idx, layout, head[:40]))
        if layout != "wizard":
            res["outcome"] = "layout_" + layout
            return res
        res["stage"] = "wizard"

        # ---- wizard step 1 ----
        okm = pick_option(ci, "Month", "March")
        okd = pick_option(ci, "Day", "14", pre_wheel=2, pre_xy=(620, 513))
        oky = pick_option(ci, "Year", "1995", pre_wheel=4, pre_xy=(752, 613))
        log("[%d] picks month=%s day=%s year=%s" % (idx, okm, okd, oky))
        if not (okm and okd and oky):
            res["stage"] = "wizard_pick"
            res["outcome"] = "pick_failed"
            return res

        s = ci.cdp.ev(JS_UN)
        if not s:
            res["stage"] = "username_field"
            res["outcome"] = "no_username_input"
            return res
        ux, uy = json.loads(s)[:2]
        ci.click_at(ux, uy)
        time.sleep(random.uniform(1.0, 1.8))
        ci.type_human(username, style="normal", p_typo=0.05, max_typos=1, initial_pause=(0.6, 1.4))
        time.sleep(random.uniform(1.0, 2.0))

        s = ci.cdp.ev(JS_MALE)
        if s:
            mx, my = json.loads(s)[:2]
            ci.click_at(mx, my)
        time.sleep(random.uniform(1.2, 2.0))
        ci.move_to(700, 533)
        time.sleep(random.uniform(0.5, 0.9))
        ci.cdp.shot(os.path.join(WORK, "auto%02d_wizfilled.png" % idx))
        res["stage"] = "wizard_filled"

        s = ci.cdp.ev(JS_CONT)
        if not s:
            res["outcome"] = "no_continue_btn"
            return res
        cx, cy = json.loads(s)[:2]
        ci.click_at(cx, cy)
        time.sleep(random.uniform(5.5, 7.5))
        ci.cdp.shot(os.path.join(WORK, "auto%02d_step2.png" % idx))
        res["stage"] = "step2"

        # ---- password ----
        s = ci.cdp.ev(JS_PW)
        if not s:
            res["outcome"] = "no_password_input"
            log("[%d] no password input (url %s)" % (idx, url(ci)[:70]))
            return res
        px, py = json.loads(s)[:2]
        ci.move_to(560, 433)
        time.sleep(random.uniform(0.4, 0.8))
        ci.click_at(px, py)
        time.sleep(random.uniform(0.9, 1.6))
        ci.type_human(password, style="password", p_typo=0.04, max_typos=1, initial_pause=(0.5, 1.2))
        time.sleep(random.uniform(0.8, 1.5))
        ci.move_to(600, 433)
        time.sleep(0.3)
        ci.cdp.shot(os.path.join(WORK, "auto%02d_pw.png" % idx))
        res["stage"] = "password_typed"

        # ---- Add password (retries on the generic error) ----
        for k in range(1, 4):
            s = ci.cdp.ev(JS_ADDPW)
            if not s:
                log("[%d] Add password button not found" % idx)
                break
            bx, by, dis = json.loads(s)
            if dis:
                time.sleep(2)
                continue
            ci.click_at(bx, by)
            log("[%d] clicked Add password (%d,%d) try %d" % (idx, bx, by, k))
            tclick = time.time()
            st = "pending"
            while time.time() - tclick < 30:
                st = outcome(ci)
                if st != "pending":
                    break
                time.sleep(0.5)
            ci.cdp.shot(os.path.join(WORK, "auto%02d_after%d.png" % (idx, k)))
            res["click%d" % k] = st
            if st == "ok":
                break
            if st == "captcha":
                log("[%d] PX captcha shown (try %d)" % (idx, k))
                break
            if st == "unknown_error":
                log("[%d] unknown error (try %d)" % (idx, k))
                time.sleep(random.uniform(12, 20))
            else:
                log("[%d] still pending after try %d" % (idx, k))

        res["outcome"] = outcome(ci)
        res["final_url"] = url(ci)[:120]
        ci.cdp.shot(os.path.join(WORK, "auto%02d_final.png" % idx))
        log("[%d] outcome=%s url=%s" % (idx, res["outcome"], url(ci)[:70]))
        return res
    except Exception as e:
        import traceback
        res["err"] = traceback.format_exc()[-400:]
        log("[%d] exception: %s" % (idx, e))
        return res
    finally:
        try:
            if ci is not None:
                ci.cdp.shot(os.path.join(WORK, "auto%02d_end.png" % idx))
        except Exception:
            pass
        close_browser(cdp_port)
        try:
            if relay is not None:
                relay.terminate()
        except Exception:
            pass


def main():
    os.makedirs(WORK, exist_ok=True)
    proxies = load_proxies()
    start = int(sys.argv[1]) if len(sys.argv) > 1 else 0
    count = int(sys.argv[2]) if len(sys.argv) > 2 else len(proxies)
    log("=== auto_signup start: %d proxies, idx %d..%d ===" % (len(proxies), start, start + count - 1))
    for i in range(start, min(start + count, len(proxies))):
        username = NAMES[i]
        password = WORDS1[i] + WORDS2[i] + str(random.randint(10, 99))
        res = attempt(i, proxies[i], username, password)
        res["password"] = password
        with open(OUT, "a", encoding="utf-8") as f:
            f.write(json.dumps(res) + "\n")
        log("[%d] RESULT %s %s" % (i, username, res.get("outcome")))
    log("=== auto_signup done ===")


if __name__ == "__main__":
    main()
