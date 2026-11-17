"""WebView2 driver v11 -- full OS-level input edition.

The account that succeeded (SunnyFalcon4525) proved the rule: PerimeterX
accepts real Win32 input and refuses synthetic CDP input. From now on:
  - CDP is used ONLY to READ state (rects, values, buttons) and manage
    network (UA override, cookies, interception).
  - EVERY mouse move, click and keystroke goes through win32_input
    (SendInput -> real OS input queue), with human pacing and jitter.
"""

import json
import os
import random
import sys
import time

import requests
import websocket

import win32_input as w32
from px_solver import load_env, solve_px

load_env()

PORT = 9225
URL = "https://www.roblox.com/createaccount"
PROXY = os.environ.get("WV2_PROXY", "")
CHROME_UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
             "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36")
APP_UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
          "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36 Edg/157.0.0.0 "
          "RobloxNewBrowser Roblox/WinInetRobloxApp/0.747.0.7471481 "
          "(GlobalDist; RobloxDirectDownload) GAMEPADNAVIGATION")

_msg_id = 0


def rpc(ws, method, params=None, timeout=60):
    global _msg_id
    _msg_id += 1
    ws.send(json.dumps({"id": _msg_id, "method": method, "params": params or {}}))
    ws.settimeout(timeout)
    while True:
        msg = json.loads(ws.recv())
        if msg.get("id") == _msg_id:
            if "error" in msg:
                raise RuntimeError(msg["error"].get("message", str(msg["error"])))
            return msg.get("result", {})
        if msg.get("id") is None and msg.get("method"):
            continue


def ev(ws, expr):
    r = rpc(ws, "Runtime.evaluate",
            {"expression": expr, "returnByValue": True, "awaitPromise": True})
    if r.get("exceptionDetails"):
        raise RuntimeError(str(r["exceptionDetails"])[:120])
    return r.get("result", {}).get("value")


INTERCEPT = r"""
window.__net = [];
if (!window.__w) {
  window.__w = true;
  const of = fetch;
  window.fetch = async (...a) => {
    const r = await of.apply(this, a);
    try { r.clone().text().then(t => window.__net.push({u: String(a[0]&&a[0].url||a[0]), s: r.status, b: t.slice(0,300)})); } catch (e) {}
    return r;
  };
  const ox = XMLHttpRequest.prototype.open, os = XMLHttpRequest.prototype.send;
  XMLHttpRequest.prototype.open = function(m,u){ this.__u=u; return ox.apply(this,arguments); };
  XMLHttpRequest.prototype.send = function(){
    this.addEventListener('loadend', () => { try { window.__net.push({u:String(this.__u), s:this.status, b:String(this.responseText).slice(0,300)}); } catch(e){} });
    return os.apply(this, arguments);
  };
}
'instrumented'
"""

CENTER = r"""
(() => {
  const e = {EXPR};
  if (!e) return null;
  e.scrollIntoView({block:'center'});
  const b = e.getBoundingClientRect();
  return {x: Math.round(b.x + b.width/2), y: Math.round(b.y + b.height/2)};
})()
"""


def main():
    DIRECT = not os.environ.get("WV2_PROXY")
    if DIRECT:
        print("DIRECT mode (home connection): no proxy, no minted cookies")

    out = {}
    if not DIRECT:
        print("minting the _px3 set ...")
        t0 = time.time()
        for _ in range(3):
            try:
                out = solve_px("halva", URL, PROXY, os.environ["PX_SOLVER_KEY"],
                               "PXbf8PROpW")
                break
            except Exception as e:
                print(f"  mint attempt failed ({type(e).__name__}), retrying ...")
                time.sleep(3)
        if not out:
            print("mint failed after retries")
            return 2
        print(f"minted in {time.time()-t0:.1f}s: {sorted(out.get('cookies') or {})}")

    targets = requests.get(f"http://127.0.0.1:{PORT}/json/list", timeout=5).json()
    page = next(t for t in targets if t.get("type") == "page")
    ws = websocket.create_connection(page["webSocketDebuggerUrl"])
    print(f"attached: {page['title']}")

    # --- network layer (CDP): Chrome UA to render the form, cookies, intercept
    rpc(ws, "Network.setUserAgentOverride", {"userAgent": CHROME_UA})
    rpc(ws, "Network.setExtraHTTPHeaders",
        {"headers": {"Accept-Language": "en-US,en;q=0.9"}})
    try:
        ev(ws, f"location.href = '{URL}'; 'go'")
    except Exception:
        pass
    for _ in range(45):
        time.sleep(1)
        try:
            if ev(ws, "!!document.getElementById('signup-username')"):
                break
        except Exception:
            pass
    else:
        print("form did not render")
        return 1
    print("signup form rendered under Chrome UA")

    if not DIRECT:
        for name, value in (out.get("cookies") or {}).items():
            rpc(ws, "Network.setCookie",
                {"name": name, "value": value, "domain": ".roblox.com",
                 "path": "/"})
        print("planted the minted cookie set")
    ev(ws, INTERCEPT)

    # --- OS input layer
    if not w32.find_host_window():
        print("HOST WINDOW NOT FOUND")
        return 3
    w32.set_scale(ev(ws, "window.innerWidth"))
    w32.focus()
    print(f"OS input ready (scale={w32._scale:.3f})")

    def os_rect(expr):
        return ev(ws, CENTER.replace("{EXPR}", expr))

    def os_click_expr(expr):
        r = os_rect(expr)
        if not r:
            return False
        w32.click_at(r["x"], r["y"])
        return True

    def os_click_text(text):
        esc = text.replace("'", "\\'")
        r = os_rect(f"""
          Array.from(document.querySelectorAll('*'))
            .filter(e => e.offsetParent !== null && e.children.length === 0
                      && (e.textContent || '').trim() === '{esc}')
            .pop()
        """)
        if not r:
            return False
        w32.click_at(r["x"], r["y"])
        return True

    def os_click_btn(regex):
        return os_click_expr(f"""
            Array.from(document.querySelectorAll('button,[role=button]'))
              .filter(b => b.offsetParent !== null && !b.disabled
                       && b.getAttribute('aria-disabled') !== 'true')
              .find(b => /{regex}/i.test((b.innerText||'') + ' ' + (b.getAttribute('aria-label')||'')))
        """)

    pwd = "Aa12345678!x"
    user = "SunnyFalcon" + str(int(time.time()) % 10000)

    def cookie_now():
        try:
            c = rpc(ws, "Network.getCookies",
                    {"urls": ["https://www.roblox.com/"]}).get("cookies", [])
            return next((ck["value"] for ck in c
                         if ck["name"] == ".ROBLOSECURITY"), None)
        except Exception:
            return None

    def wait_cookie(secs, quiet=True):
        rob = None
        for i in range(max(1, secs // 2)):
            time.sleep(2)
            rob = cookie_now()
            if rob:
                if not quiet:
                    print(f"    cookie landed at t+{(i+1)*2}s")
                return rob
        return None

    def save_account(rob):
        print("\n.ROBLOSECURITY PRESENT -- ACCOUNT CREATED")
        open("rob_cookie.txt", "w").write(rob)
        with open("created.txt", "a", encoding="utf-8") as f:
            f.write(f"{user}:{pwd}:.ROBLOSECURITY={rob}\n")
        print(f"saved {user} to created.txt")

    classic = ev(ws, "!!document.getElementById('signup-password')")
    print(f"build: {'classic' if classic else 'wizard'}")

    def select_shown(sid):
        try:
            return ev(ws, f"""
                (() => {{ const s = document.getElementById('{sid}');
                  if (!s) return '?';
                  if (s.tagName === 'SELECT' && s.selectedOptions[0])
                    return s.selectedOptions[0].text;
                  return (s.innerText||'').trim().split('\\n')[0].slice(0,20); }})()
            """)
        except Exception:
            return '?'

    # 1) birthday
    if classic:
        # NATIVE <select>: OS click opens the Win32 popup (invisible to the
        # DOM); drive it with keyboard typeahead + Enter, like a human.
        for sid, want in (("MonthDropdown", "January"), ("DayDropdown", "15"),
                          ("YearDropdown", "1995")):
            os_click_expr(f"document.getElementById('{sid}')")
            w32.pause("short")
            w32.type_text(want)
            w32.press_key(w32.VK_RETURN)
            w32.pause("short")
            print(f"  {sid} <- {want}: shows {select_shown(sid)!r}")
    else:
        for trig, want in (("MonthDropdown", "January"), ("DayDropdown", "15"),
                           ("YearDropdown", "1995")):
            ok = os_click_expr(f"document.getElementById('{trig}')")
            if not ok:
                print(f"  {trig}: trigger missing")
                continue
            w32.pause("short")
            hit = os_click_text(want)
            w32.pause("short")
            print(f"  {trig} <- {want}: {'picked' if hit else 'option not found'} "
                  f"(shows {select_shown(trig)!r})")
    w32.pause("medium")

    # 2) username -- OS click, select-all, OS type
    os_click_expr("document.getElementById('signup-username')")
    w32.pause("short")
    w32.ctrl_a()
    w32.press_key(w32.VK_BACK)
    w32.type_text(user)
    w32.pause("short")
    uval = ev(ws, "document.getElementById('signup-username').value")
    print(f"username typed: {uval}")

    # 3) gender -- OS click on the Female control (button, radio or label)
    g = os_click_btn("^female$") or os_click_expr("""
        Array.from(document.querySelectorAll('input[type=radio],label'))
          .find(e => e.offsetParent !== null && /female/i.test((e.innerText||'') + (e.value||'')))
    """)
    print(f"gender: {'clicked' if g else 'not found'}")
    w32.pause("medium")

    if classic:
        # 4-classic) password (OS), flip UA, Sign Up (OS) -- cookie checked
        # after EVERY final-step action (creation can land mid-pipeline)
        os_click_expr("document.getElementById('signup-password')")
        w32.pause("short")
        w32.type_text(pwd)
        w32.pause("short")
        plen = ev(ws, "document.getElementById('signup-password').value.length")
        print(f"password typed: {plen} chars")
        rob = wait_cookie(6)
        if rob:
            save_account(rob)
            return 0
        rpc(ws, "Network.setUserAgentOverride", {"userAgent": APP_UA})
        print("UA flipped to the Roblox app identity")
        w32.pause("short")
        ok = os_click_btn("sign\\s*up")
        print(f"Sign Up -> OS click: {ok}")
        rob = wait_cookie(30, quiet=False)
        if rob:
            save_account(rob)
            return 0
        # the "try again" pattern: form still alive -> re-click, re-check
        for retry in range(3):
            alive = ev(ws, "!!document.getElementById('signup-username')")
            if not alive:
                rob = wait_cookie(10)
                if rob:
                    save_account(rob)
                    return 0
                print("form gone after submit; checking one more time done")
                break
            print(f"form alive; retry #{retry+1} after PX re-score")
            w32.focus()
            time.sleep(random.uniform(12, 18))
            w32.pause("medium")
            os_click_btn(submit_re := "sign\\s*up")
            rob = wait_cookie(30, quiet=False)
            if rob:
                save_account(rob)
                return 0
        print("no account captured in this window")
        return 1
    else:
        final_fired = False

    if not classic:
        for attempt in range(14):
            # passkey dialog open?
            panel_open = ev(ws, """
                !!Array.from(document.querySelectorAll('[role=dialog],[aria-modal=true]'))
                    .find(e => e.offsetParent !== null)
            """)
            if panel_open:
                ok = os_click_expr("""
                    Array.from(document.querySelectorAll('[role=dialog],[aria-modal=true]'))
                      .filter(d => d.offsetParent !== null)
                      .flatMap(d => Array.from(d.querySelectorAll('button,[role=button]')))
                      .find(b => /\\bback\\b/i.test((b.innerText||'') + ' ' + (b.getAttribute('aria-label')||'')))
                """)
                print(f"catch-up[{attempt}]: passkey DIALOG -> Back: {ok}")
                w32.pause("short")
                continue
            pw = ev(ws, "(document.getElementById('signup-v2-password')||{}).value ? document.getElementById('signup-v2-password').value.length : 0")
            cont = ev(ws, """
                (() => {
                  const bs = Array.from(document.querySelectorAll('button,[role=button]'))
                    .filter(b => b.offsetParent !== null);
                  const lab = b => ((b.innerText||'') + ' ' + (b.getAttribute('aria-label')||''));
                  const c = bs.find(b => /\\bcontinue\\b/i.test(lab(b)));
                  return c ? !(c.disabled || c.getAttribute('aria-disabled') === 'true') : null;
                })()
            """)
            if pw == 0 and cont:
                ok = os_click_btn("\\bcontinue\\b")
                print(f"catch-up[{attempt}]: Continue -> OS click: {ok}")
                w32.pause("medium")
                continue
            if pw == 0 and cont is not True:
                # password step: OS click into the input, OS type
                r = ev(ws, """
                    (() => {
                      const p = document.getElementById('signup-v2-password');
                      if (!p) return null;
                      p.scrollIntoView({block:'center'});
                      const b = p.getBoundingClientRect();
                      return {x: Math.round(b.x + b.width*0.15), y: Math.round(b.y + b.height/2)};
                    })()
                """)
                if r:
                    w32.click_at(r["x"], r["y"])
                    w32.pause("short")
                    w32.type_text(pwd)
                    w32.pause("short")
                now = ev(ws, "document.getElementById('signup-v2-password').value.length")
                print(f"catch-up[{attempt}]: pw step -> field holds {now} chars")
                rob = wait_cookie(6)
                if rob:
                    save_account(rob)
                    return 0
                continue
            if pw > 0 and not final_fired:
                # password filled: OS click Add password, flip UA, final Continue
                ok = os_click_btn("add\\s*password")
                print(f"catch-up[{attempt}]: Add password -> OS click: {ok}")
                w32.pause("short")
                rob = wait_cookie(20, quiet=False)
                if rob:
                    save_account(rob)
                    return 0
                w32.pause("medium")
                rpc(ws, "Network.setUserAgentOverride", {"userAgent": APP_UA})
                print("UA flipped to the Roblox app identity")
                w32.pause("short")
                ok2 = os_click_btn("\\bcontinue\\b")
                print(f"catch-up[{attempt}]: final Continue -> OS click: {ok2}")
                rob = wait_cookie(30, quiet=False)
                if rob:
                    save_account(rob)
                    return 0
                # the "try again" pattern
                for retry in range(3):
                    alive = ev(ws, "!!document.getElementById('signup-username')")
                    if not alive:
                        rob = wait_cookie(10)
                        if rob:
                            save_account(rob)
                            return 0
                        break
                    print(f"form alive; retry #{retry+1} after PX re-score")
                    w32.focus()
                    time.sleep(random.uniform(12, 18))
                    w32.pause("medium")
                    os_click_btn("\\bcontinue\\b")
                    rob = wait_cookie(30, quiet=False)
                    if rob:
                        save_account(rob)
                        return 0
                print("no account captured in this window")
                return 1
            if pw > 0 and final_fired:
                print(f"catch-up[{attempt}]: submitted; watching")
                break
            print(f"catch-up[{attempt}]: idle (cont={cont}, pw={pw})")
            w32.pause("medium")

    # 5) final sweep: cookie can land even after the loops end
    rob = wait_cookie(12)
    if rob:
        save_account(rob)
        return 0
    print("no account captured in this window")
    print("done; window stays open until the host stops.")
    return 1


if __name__ == "__main__":
    sys.exit(main())
