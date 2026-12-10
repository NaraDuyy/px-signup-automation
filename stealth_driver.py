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
import pathlib
import queue
import threading
import random
import string
import sys
import time

try:                              # page text can contain glyphs cp1252 lacks (▼ …)
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    sys.stderr.reconfigure(encoding="utf-8", errors="replace")
except Exception:
    pass

_r = random
_DOM_SRC = None  # cache for dom_dump.js

import requests
import websocket

try:
    import win32_input as w32

    _OS_INPUT = os.environ.get("STEALTH_CDP", "0") != "1"
    FAITHFUL = os.environ.get("FAITHFUL_INPUT", "0") == "1"
    FAITHFUL_SELECTS = os.environ.get("FAITHFUL_SELECTS", "0") == "1"
except Exception:
    w32 = None
    _OS_INPUT = False
    FAITHFUL = False
    FAITHFUL_SELECTS = False

from px_solver import load_env, solve_px

load_env()

# 75s sat well past the point where a success answers: on live data
# successful attempts answer at p99 ~= 51s after the submit click, and every
# no_answer failure was paying the full 75s. 60s keeps ~1% of the tail and
# hands ~15-20s of slot time back on every failed attempt.
SUBMIT_WAIT = int(__import__('os').environ.get('SUBMIT_WAIT', '75'))
PORT = int(os.environ.get("WV2_PORT", "9225"))
DRIVER_VERSION = "stealth-1 " + "2026-11-18 d"   # printed on start so a log proves which code ran
URL = "https://www.roblox.com/createaccount"
try:
    import proxy_config
    PROXY = proxy_config.url()
except Exception:
    PROXY = os.environ.get("WV2_PROXY", "")
_FP_UA = ""      # the UA this window committed to at session start
CHROME_UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
             "(KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36")
APP_UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
          "(KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36 Edg/158.0.0.0 "
          "RobloxNewBrowser Roblox/WinInetRobloxApp/0.747.0.7471481 "
          "(GlobalDist; RobloxDirectDownload) GAMEPADNAVIGATION")

def verify_mint(cookies, proxy, ua):
    """Is the freshly minted _px3 actually accepted from this exit + this UA?"""
    if not cookies:
        return False, "no cookies"
    s = requests.Session()
    for k, v in cookies.items():
        s.cookies.set(k, v, domain=".roblox.com")
    try:
        r = s.get("https://www.roblox.com/camel",
                  headers={"user-agent": ua, "accept-language": "en-US,en;q=0.9"},
                  proxies={"http": proxy, "https": proxy}, timeout=25)
    except Exception as e:
        return False, type(e).__name__
    body = (r.text or "")[:6000].lower()
    bad = (r.status_code in (403, 429) or "captcha-delivery" in body
           or "px-captcha" in body or "press &amp; hold" in body or "px-block" in body)
    return (not bad), r.status_code


_msg_id = 0
_WS = None


def _reconnect():
    """Re-attach to the page target after a websocket failure."""
    global _WS
    try:
        targets = requests.get(f"http://127.0.0.1:{PORT}/json/list",
                               timeout=5).json()
        page = next(t for t in targets if t.get("type") == "page")
        _WS = websocket.create_connection(page["webSocketDebuggerUrl"],
                                          timeout=10)
        return True
    except Exception:
        return False


def _create_blank_target():
    """Target.createTarget over the browser socket; a page session may refuse it."""
    try:
        ver = requests.get(f"http://127.0.0.1:{PORT}/json/version", timeout=5).json()
        bws = websocket.create_connection(ver["webSocketDebuggerUrl"], timeout=10)
        try:
            return rpc(bws, "Target.createTarget", {"url": "about:blank"}).get("targetId")
        finally:
            try:
                bws.close()
            except Exception:
                pass
    except Exception as e:
        print(f"  reopen: browser createTarget failed ({type(e).__name__})")
        return None


def reopen_tab(ws_old=None, fp=None):
    """Half-loaded shell / error page with no inputs: a reload often re-serves
    the same shell, so open a NEW TAB and attach to it.

    A new target does not inherit any of the session overrides -- UA, timezone,
    locale and the new-document script all live on the old target -- so the
    identity is installed on the new tab BEFORE it navigates. Creating it
    straight on URL was the old behaviour and served the first document as the
    real machine, which is worse than no spoof at all.
    """
    global _WS
    tid = _create_blank_target()
    if tid is None:
        try:
            tid = rpc(ws_old, "Target.createTarget", {"url": "about:blank"}).get("targetId")
        except Exception:
            try:
                tid = requests.put(f"http://127.0.0.1:{PORT}/json/new?about:blank",
                                   timeout=5).json().get("id")
            except Exception as e:
                print(f"  reopen: could not open a tab ({type(e).__name__})")
                return False
    # wait for the target to appear instead of a blind sleep
    page = None
    for _ in range(40):
        try:
            targets = requests.get(f"http://127.0.0.1:{PORT}/json/list", timeout=5).json()
        except Exception:
            targets = []
        page = next((t for t in targets if t.get("id") == tid), None)
        if page:
            break
        time.sleep(0.25)
    if not page:
        print("  reopen: new tab never appeared")
        return False
    try:
        if _WS is not None:
            _WS.close()
    except Exception:
        pass
    _WS = websocket.create_connection(page["webSocketDebuggerUrl"], timeout=10)
    for _dom in ("Page.enable", "Network.enable"):
        try:
            rpc(_WS, _dom)
        except Exception:
            pass
    if fp:
        try:
            import fingerprint as _fpre
            fails = _fpre.apply(_WS, rpc, fp)
        except Exception as e:
            fails = [type(e).__name__]
        print("  reopen: identity on new tab"
              + (f" (partial: {','.join(fails)})" if fails else ""))
    try:
        ev(_WS, f"location.href = '{URL}'; 'go'")
    except Exception:
        pass
    print(f"  reopen: attached to new tab {page.get('id','?')[:8]} -> {page.get('url','')[:60]}")
    return True



# --- threaded CDP client (CDP_THREADED=1) ------------------------------------
# Blocking recv() per command is what makes a navigation race hang forever: the
# reader below demultiplexes responses by id and parks events, so every call has
# a hard timeout and the failure names the method that stalled.
_READER = {"pending": {}, "lock": threading.Lock(), "alive": False, "thread": None}


def _start_reader(ws):
    _READER["alive"] = True

    def loop():
        while _READER["alive"]:
            try:
                raw = ws.recv()
            except Exception as e:
                _READER["alive"] = False
                with _READER["lock"]:
                    pend = list(_READER["pending"].values())
                    _READER["pending"].clear()
                for q in pend:
                    q.put({"error": {"message": f"socket dead: {type(e).__name__}"}})
                return
            if not raw:
                continue
            try:
                msg = json.loads(raw)
            except Exception:
                continue
            mid = msg.get("id")
            if mid is None:
                continue
            with _READER["lock"]:
                q = _READER["pending"].pop(mid, None)
            if q:
                q.put(msg)

    t = threading.Thread(target=loop, daemon=True)
    _READER["thread"] = t
    t.start()


def _rpc_threaded(ws, method, params, timeout):
    global _msg_id
    if not _READER["alive"]:
        _start_reader(ws)
    _msg_id += 1
    mid = _msg_id
    q = queue.Queue()
    with _READER["lock"]:
        _READER["pending"][mid] = q
    try:
        ws.send(json.dumps({"id": mid, "method": method, "params": params or {}}))
        try:
            msg = q.get(timeout=timeout)
        except queue.Empty:
            with _READER["lock"]:
                _READER["pending"].pop(mid, None)
            raise TimeoutError(f"{method} id={mid} timed out after {timeout}s")
        if "error" in msg:
            raise RuntimeError(msg["error"].get("message", str(msg["error"])))
        return msg.get("result", {})
    finally:
        pass




def _cdp_type(ws, text, lo=0.05, hi=0.13):
    """Type one character at a time as real key events (keydown/keypress/input/
    keyup) over CDP. Unlike OS input this is scoped to the tab, so 48 windows
    can type at once without fighting over the OS focus."""
    for ch in text:
        shift = ch.isupper() or ch in '!@#$%^&*()_+{}|:"<>?~'
        if ch.isalpha():
            code = "Key" + ch.upper()
            vk = ord(ch.upper())
        elif ch.isdigit():
            code = "Digit" + ch
            vk = ord(ch)
        elif ch in "_ -":
            code, vk = ("Minus", 0xBD) if ch == "_" else ("Minus", 0xBD)
        else:
            code, vk = "", 0
        base = {"type": "keyDown", "key": ch, "code": code, "text": ch,
                "unmodifiedText": ch, "windowsVirtualKeyCode": vk,
                "nativeVirtualKeyCode": vk, "modifiers": 8 if shift else 0}
        rpc(ws, "Input.dispatchKeyEvent", base)
        time.sleep(random.uniform(0.015, 0.045))
        up = dict(base)
        up["type"] = "keyUp"
        up.pop("text", None)
        up.pop("unmodifiedText", None)
        rpc(ws, "Input.dispatchKeyEvent", up)
        time.sleep(random.uniform(lo, hi))


def print_beh(ws, tag):
    """Trust, focus and geometry: the three surfaces a scripted client leaks."""
    js = ("(() => { const b = window.__beh || {}; return JSON.stringify({b:b,"
          "sx:window.screenX,sy:window.screenY,ow:window.outerWidth,oh:window.outerHeight,"
          "iw:window.innerWidth,ih:window.innerHeight,dpr:window.devicePixelRatio,"
          "focus:document.hasFocus(),vis:document.visibilityState,"
          "wd:navigator.webdriver,sw:screen.width,sh:screen.height}); })()")
    try:
        out = ev(ws, js) or ""
        print(f"  [beh:{tag}] {out[:600]}", flush=True)
    except Exception as _e:
        print(f"  [beh:{tag}] failed {type(_e).__name__}", flush=True)


def dismiss_passkey_x11():
    """The passkey prompt on Linux is a native X11 dialog, so CDP cannot see it.
    A single Escape to the focused window cancels it, which is what the user
    does manually, and the signup continues."""
    import subprocess
    try:
        if w32 is not None:
            w32.press_key(0x1B)  # VK_ESCAPE through SendInput
            print("  [dbg] sent Escape to the passkey dialog", flush=True)
            return True
        env = dict(os.environ)
        env.setdefault("DISPLAY", ":99")
        subprocess.run(["xdotool", "key", "--clearmodifiers", "Escape"],
                       env=env, timeout=5,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        print("  [dbg] sent Escape to the passkey dialog", flush=True)
        return True
    except Exception as e:
        print(f"  [dbg] escape failed {type(e).__name__}", flush=True)
        return False


def dismiss_passkey_popup(our_title_hint=""):
    """The passkey prompt opens as a SEPARATE browser window; cancelling it is
    what lets the signup continue. Close any extra page target over the DevTools
    HTTP API (that is the same as clicking Cancel)."""
    import requests as _rq
    try:
        base = f"http://127.0.0.1:{PORT}"
        targets = _rq.get(base + "/json/list", timeout=4).json()
    except Exception:
        return 0
    closed = 0
    for t in targets:
        if t.get("type") not in ("page", "other"):
            continue
        url = (t.get("url") or "").lower()
        title = (t.get("title") or "").lower()
        ours = our_title_hint.lower() in title or "createaccount" in url
        if ours:
            continue
        # anything else that appeared (about:blank popup, chrome:// settings, webauthn)
        if url in ("", "about:blank") or "passkey" in url or "webauthn" in url            or "passkey" in title or "verify" in title:
            try:
                _rq.get(base + "/json/close/" + t["id"], timeout=4)
                print(f"  [dbg] closed passkey window: {url[:48] or title[:32]}", flush=True)
                closed += 1
            except Exception:
                pass
    return closed


def rpc(ws, method, params=None, timeout=60):
    global _msg_id, _WS
    if _WS is None:
        _WS = ws
    if os.environ.get("CDP_THREADED") == "1":
        return _rpc_threaded(_WS, method, params, timeout)
    for attempt in range(3):
        try:
            _WS.settimeout(timeout)
            _msg_id += 1
            _WS.send(json.dumps({"id": _msg_id, "method": method,
                                 "params": params or {}}))
            while True:
                msg = json.loads(_WS.recv())
                if msg.get("id") == _msg_id:
                    if "error" in msg:
                        raise RuntimeError(msg["error"].get("message",
                                                            str(msg["error"])))
                    return msg.get("result", {})
                if msg.get("id") is None and msg.get("method"):
                    continue
        except RuntimeError:
            raise
        except Exception as _e:
            # websocket died or timed out: re-attach and retry the call.
            # Log what actually failed -- a 60s timeout on a busy page is not
            # the same thing as a dead engine, but both land here.
            try:
                _alive = bool(requests.get(f"http://127.0.0.1:{PORT}/json/list",
                                           timeout=3).ok)
            except Exception:
                _alive = False
            print(f"  [cdp] {method} failed ({type(_e).__name__}: "
                  f"{str(_e)[:60]}) port_alive={_alive} attempt={attempt}",
                  flush=True)
            if attempt >= 2:
                raise SystemExit("CDP DEAD: engine gone, aborting run")
            time.sleep(1)
            if not _reconnect():
                raise SystemExit("CDP DEAD: engine gone, aborting run")
    return {}


def ev(ws, expr):
    r = rpc(ws, "Runtime.evaluate",
            {"expression": expr, "returnByValue": True, "awaitPromise": True})
    if r.get("exceptionDetails"):
        # page navigated mid-evaluate or the JS threw: treat as "no value"
        # instead of killing the whole run
        return None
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
    global _FP_UA
    print(f"driver {DRIVER_VERSION}", flush=True)
    DIRECT = not PROXY
    if DIRECT:
        print("DIRECT mode (home connection): no proxy, no minted cookies")

    out = {}
    pre = os.environ.get("PX_COOKIES_FILE", "")
    if pre and pathlib.Path(pre).exists():
        out = {"cookies": json.loads(pathlib.Path(pre).read_text(encoding="utf-8"))}
        print(f"using pre-minted cookies from {pre}: "
              f"{sorted(out.get('cookies') or {})}")
    if os.environ.get("PX_NO_MINT"):
        print("NO-MINT mode: relying on the exit's reputation (residential IP)")
        out = {}
    if not DIRECT and not out and not os.environ.get("PX_NO_MINT"):
        print("minting the _px3 set ...")
        t0 = time.time()
        for _ in range(3):
            try:
                out = solve_px(
                    os.environ.get("PX_SOLVER_PROVIDER", "halva,solvehub"),
                    URL, PROXY, "", "PXbf8PROpW", user_agent=CHROME_UA)
                break
            except Exception as e:
                print(f"  mint attempt failed ({type(e).__name__}), retrying ...")
                time.sleep(3)
        if not out:
            print("mint failed after retries")
            return 2
        ok, why = verify_mint(out.get("cookies") or {}, PROXY, CHROME_UA)
        if not ok:
            print(f"mint check: rejected ({why}) -> minting again for THIS window")
            got = False
            for _ in range(2):
                try:
                    out2 = solve_px(os.environ.get("PX_SOLVER_PROVIDER", "halva,solvehub"),
                                    URL, PROXY, "", "PXbf8PROpW", user_agent=CHROME_UA)
                except Exception as e:
                    print(f"  re-mint failed ({type(e).__name__})")
                    continue
                ok2, why2 = verify_mint(out2.get("cookies") or {}, PROXY, CHROME_UA)
                if ok2:
                    out, got = out2, True
                    print(f"mint check: accepted after re-mint ({why2})")
                    break
                print(f"mint check: still rejected ({why2})")
            if not got:
                print("mint check: giving up on this window before submit")
                return 3
        print(f"minted in {time.time()-t0:.1f}s: {sorted(out.get('cookies') or {})}")

    targets = requests.get(f"http://127.0.0.1:{PORT}/json/list", timeout=5).json()
    page = next(t for t in targets if t.get("type") == "page")
    ws = websocket.create_connection(page["webSocketDebuggerUrl"])
    print(f"attached: {page['title']}")

    # The profile now persists between attempts (recreating it cost ~100% CPU in
    # profile writes), so wipe the identity here instead: no cookies, no storage,
    # no cache -- the browser process stays warm, the session does not.
    if os.environ.get("WV2_CLEAR_STATE", "1") == "1":
        # Cookies and storage MUST go between accounts (isolation). The HTTP cache
        # must not: it is only static assets, and re-downloading them every
        # attempt is pure bandwidth. WV2_CLEAR_CACHE=0 keeps the cache warm.
        _clear = [("Network.clearBrowserCookies", {})]
        if os.environ.get("WV2_CLEAR_CACHE", "1") == "1":
            _clear.append(("Network.clearBrowserCache", {}))
        _clear += [
            ("Storage.clearDataForOrigin",
             {"origin": "https://www.roblox.com", "storageTypes": "all"}),
            ("Storage.clearDataForOrigin",
             {"origin": "https://auth.roblox.com", "storageTypes": "all"}),
        ]
        for _m, _p in _clear:
            try:
                rpc(ws, _m, _p)
            except Exception:
                pass
        try:
            ev(ws, "try{localStorage.clear();sessionStorage.clear();}catch(e){};'ok'")
        except Exception:
            pass
        print("state cleared (cookies/storage/cache)", flush=True)

    # --- network layer (CDP): Chrome UA to render the form, cookies, intercept
    # This is the first thing the page sees, so it has to be the same identity
    # the rest of the session will use. A bare setUserAgentOverride here nulls
    # navigator.userAgentData (brands=[], platform='') for the document that PX
    # actually scores, so take the UA and the client hints from the fingerprint.
    _FP_EARLY = None
    try:
        # Page.addScriptToEvaluateOnNewDocument is accepted but never fires
        # unless the Page domain is enabled -- that is why the identity script
        # silently did nothing while the CDP-level overrides (UA, timezone)
        # still applied. Network.enable is the same story for setBlockedURLs.
        for _dom in ("Page.enable", "Network.enable"):
            try:
                rpc(ws, _dom)
            except Exception as _de:
                print(f"  domain {_dom} failed: {type(_de).__name__}", flush=True)
        import fingerprint as _fpe
        _pe = _fpe.profile(int(os.environ.get("STEALTH_SEED", "1")))
        _FP_UA = _pe["ua"]
        # The identity has to exist before the first document that matters is
        # created. setUserAgentOverride only affects requests, so timezone,
        # locale, hardware and screen are registered here as a new-document
        # script -- ahead of the navigation below -- and the already-loaded
        # document is patched too in case the host opened something at boot.
        _fails = _fpe.apply(ws, rpc, _pe)
        _FP_EARLY = _pe
        print("fingerprint installed before navigation"
              + (f" (partial: {','.join(_fails)})" if _fails else ""), flush=True)
    except Exception as _e:
        rpc(ws, "Network.setUserAgentOverride", {"userAgent": CHROME_UA})
        print(f"fingerprint pre-nav failed: {type(_e).__name__}", flush=True)
    rpc(ws, "Network.setExtraHTTPHeaders",
        {"headers": {"Accept-Language": "en-US,en;q=0.9"}})
    if os.environ.get("BLOCK_ADS", "0") == "1":
        # Third-party analytics/ads only. The signup document and its own assets
        # are untouched, so the page renders exactly as before.
        _blocked = [
            "*google-analytics.com*", "*googletagmanager.com*", "*doubleclick.net*",
            "*googlesyndication.com*", "*facebook.net*", "*facebook.com/tr*",
            "*hotjar.com*", "*segment.io*", "*segment.com*", "*amplitude.com*",
            "*mixpanel.com*", "*sentry.io*", "*newrelic.com*", "*nr-data.net*",
            "*adsrvr.org*", "*criteo.*", "*taboola.com*", "*outbrain.com*",
            "*scorecardresearch.com*", "*quantserve.com*", "*krxd.net*",
        ]
        try:
            rpc(ws, "Network.setBlockedURLs", {"urls": _blocked})
            print("third-party blocking on", flush=True)
        except Exception as _e:
            print(f"blocking unsupported: {type(_e).__name__}", flush=True)
    try:
        _u = ""
        for _try in range(3):
            _navr = rpc(ws, "Runtime.evaluate",
                        {"expression": f"location.href = '{URL}'; 'go'",
                         "returnByValue": True, "awaitPromise": True})
            if _navr.get("exceptionDetails"):
                _ex = _navr["exceptionDetails"].get("exception", {})
                print(f"navigation threw: {str(_ex.get('description'))[:140]}", flush=True)
                break
            # a queued host navigation can override ours right after it starts,
            # so confirm the URL actually left about:blank before believing it
            _u = ""
            for _ in range(12):
                time.sleep(0.3)
                try:
                    _u = ev(ws, "location.href") or ""
                except Exception:
                    _u = ""
                if _u and "about:blank" not in _u:
                    break
            if _u and "about:blank" not in _u:
                print(f"navigation -> {_u[:50]}", flush=True)
                break
            print(f"  navigation reverted to about:blank (try {_try + 1}) -> again",
                  flush=True)
        else:
            print("navigation never left about:blank", flush=True)
    except Exception as _e:
        print(f"navigation evaluate failed: {type(_e).__name__}: {str(_e)[:100]}", flush=True)
    # Wait for the form and NORMALISE the ids: the classic and wizard builds, and
    # the French/US variants, ship different ids for the same inputs. Everything
    # downstream talks to #signup-username / #signup-password, so map whatever the
    # page actually has onto those ids once, here.
    NORMALISE = """
(() => {
  const pick = (sels) => sels.map(s => document.querySelector(s)).find(Boolean) || null;
  const wasClassic = !!document.querySelector('#signup-password');
  const v2 = !!document.querySelector('#signup-v2-password');
  const u = pick(["#signup-username", "input[name='username']", "input[id*='username']",
                  "input[autocomplete='username']"]);
  if (u && u.id !== 'signup-username') u.id = 'signup-username';
  const p = pick(["#signup-password", "#signup-v2-password", "input[type='password']",
                  "input[id*='password']"]);
  if (p && !v2 && p.id !== 'signup-password') p.id = 'signup-password';
  return JSON.stringify({u: !!u, p: !!p, uid: u ? u.id : null, pid: p ? p.id : null,
                         classic: wasClassic, v2: v2,
                         rs: document.readyState, inputs: document.querySelectorAll('input').length});
})()
"""
    rendered = False
    last = ""
    classic_hint = None
    # Successes finish by ~68s at p99 (measured over 67k accounts) and only
    # 0.1% exceed 100s, while a stalled attempt used to sit for 120s + 75s
    # in a reopened tab. Cap the wait near the real success envelope.
    render_wait = int(os.environ.get("RENDER_WAIT", "45"))
    reopen_wait = int(os.environ.get("REOPEN_WAIT", "25"))
    # 60s cap: a page that has not rendered fields by then is a dead exit,
    # not a slow one (measured worst healthy load was ~30s). The old 120s +
    # reopen loop could burn ~195s before recycling the window.
    for i in range(render_wait):
        time.sleep(1)
        try:
            last = ev(ws, NORMALISE) or ""
        except Exception:
            last = ""
        if last.startswith("{") and '"u":true' in last.replace(" ", ""):
            rendered = True
            break
        # a page that is still in 'loading' is making progress: reloading it
        # restarts the download and guarantees it never finishes, which is why
        # only a FINISHED shell with no inputs is nudged here
        _flat = last.replace(" ", "")
        if (i in (render_wait // 3, 2 * render_wait // 3)
                and 'inputs":0' in _flat and '"rs":"complete"' in _flat):
            print(f"  finished shell with no inputs at t+{i}s -> reload", flush=True)
            try:
                ev(ws, "location.reload(); 'reload'")
            except Exception:
                pass
    if not rendered and '"rs":"loading"' in last.replace(" ", ""):
        # cold navigation through a datacenter exit can take a minute; give the
        # in-flight load a grace window instead of throwing the tab away
        print(f"  still loading at t+{render_wait}s -> 30s grace", flush=True)
        for _g in range(30):
            time.sleep(1)
            try:
                last = ev(ws, NORMALISE) or ""
            except Exception:
                last = ""
            if last.startswith("{") and '"u":true' in last.replace(" ", ""):
                rendered = True
                break
    if not rendered:
        print(f"form did not render | probe={last[:120]}")
        # the error shell has no fields to type into; reloading re-serves the
        # same shell, so open a NEW TAB on the same URL and wait again
        if reopen_tab(ws, _FP_EARLY):
            print("  waiting for the form in the new tab", flush=True)
            for _i in range(reopen_wait):
                time.sleep(1)
                try:
                    last = ev(ws, NORMALISE) or ""
                except Exception:
                    last = ""
                if last.startswith("{") and '"u":true' in last.replace(" ", ""):
                    rendered = True
                    break
    if not rendered:
        print(f"form did not render after reopen | probe={last[:120]}")
        return 1
    import json as _json
    try:
        classic_hint = bool(_json.loads(last).get("classic"))
    except Exception:
        classic_hint = None
    print(f"signup form rendered under Chrome UA | {last[:100]}")

    if not DIRECT:
        want = list((out.get("cookies") or {}).keys())
        for name, value in (out.get("cookies") or {}).items():
            rpc(ws, "Network.setCookie",
                {"name": name, "value": value, "domain": ".roblox.com",
                 "path": "/"})
        try:
            jar = rpc(ws, "Network.getCookies", {"urls": [URL]}) or {}
            have = {c.get("name") for c in (jar.get("cookies") or [])}
            miss = [n for n in want if n not in have]
            print(f"planted the minted cookie set | verified={len(want)-len(miss)}/{len(want)}"
                  f" | missing={','.join(miss) or 'none'}")
            if miss:
                print("PLANT INCOMPLETE: solver cookies did not reach the browser jar")
        except Exception as _e:
            print(f"planted the minted cookie set | verify failed {type(_e).__name__}: {str(_e)[:80]}")
    ev(ws, INTERCEPT)

    # --- input layer: OS (default) or CDP stealth
    global w32
    if not _OS_INPUT:
        import w32cdp
        w32 = w32cdp.CDPShim(ws, rpc)
        if _FP_EARLY is None:
            # the pre-nav install failed; retry on the live document so the
            # session is not left with only the UA swapped
            try:
                import fingerprint as _fp
                _FP_EARLY = _fp.profile(int(os.environ.get("STEALTH_SEED", "1")))
                _fp.apply(ws, rpc, _FP_EARLY)
                _FP_UA = _FP_EARLY["ua"]
                print("STEALTH: fingerprint applied late (pre-nav failed)", flush=True)
            except Exception as e:
                print(f"STEALTH: fingerprint failed {type(e).__name__}", flush=True)
        print("STEALTH: CDP input + per-window fingerprint applied", flush=True)
        # the fingerprint is also evaluated on the live document (see
        # fingerprint.apply), so no reload is needed here -- a reload would
        # discard that patch on targets where the new-document script
        # never fires
        try:
            _w = ev(ws, "(() => { const c = document.createElement('canvas')"
                        ".getContext('webgl');"
                        " if (!c) return 'no-ctx';"
                        " const d = c.getExtension('WEBGL_debug_renderer_info');"
                        " return d ? c.getParameter(d.UNMASKED_RENDERER_WEBGL) : 'no-ext'; })()")
            print(f"  [dbg] effective webgl: {_w}", flush=True)
        except Exception:
            pass
        # read the identity back: an override that silently failed is worse
        # than none, because the session then contradicts itself
        if _FP_EARLY:
            try:
                _raw = ev(
                    ws, "JSON.stringify({ua: navigator.userAgent,"
                        " tz: Intl.DateTimeFormat().resolvedOptions().timeZone,"
                        " cores: navigator.hardwareConcurrency,"
                        " plat: navigator.platform,"
                        " w: screen.width, h: screen.height,"
                        " wd: navigator.webdriver})")
                _seen = json.loads(_raw or "{}")
                _want = {"ua": _FP_EARLY.get("ua"), "tz": _FP_EARLY.get("timezone"),
                         "cores": _FP_EARLY.get("cores"), "plat": _FP_EARLY.get("platform"),
                         "w": _FP_EARLY.get("width"), "h": _FP_EARLY.get("height")}
                _bad = [k for k, v in _want.items() if str(_seen.get(k)) != str(v)]
                print(f"  [fp] {'ok' if not _bad else 'MISMATCH:' + ','.join(_bad)}"
                      f" tz={_seen.get('tz')} cores={_seen.get('cores')}"
                      f" screen={_seen.get('w')}x{_seen.get('h')} wd={_seen.get('wd')}",
                      flush=True)
            except Exception:
                pass
    else:
        if not w32.find_host_window(f"Roblox Signup (WebView2 host) :{PORT}"):
            print("HOST WINDOW NOT FOUND")
            return 3
        w32.set_scale(ev(ws, "window.innerWidth"))
        w32.focus()
        print(f"OS input ready (scale={w32._scale:.3f})")

    # only one instance may drive the keyboard/mouse at a time; the others keep
    # booting / minting / loading while they wait for this lock
    _lock = w32.acquire_input_lock(timeout=900)
    if _lock is None:
        print("could not acquire the input lock; aborting this window")
        return 4
    import atexit
    atexit.register(w32.release_input_lock)
    print("input lock acquired")

    def os_rect(expr):
        return ev(ws, CENTER.replace("{EXPR}", expr))

    def cdp_click(expr):
        """A real trusted click: CDP delivers mousePressed/mouseReleased to this
        target only. element.click() is what a script does - isTrusted stays
        false and no pointerdown ever happens, which a scorer can see."""
        r = ev(ws, "(() => { const e = " + expr + "; if (!e) return null;"
                    " e.scrollIntoView({block:'center'});"
                    " const b = e.getBoundingClientRect();"
                    " return {x: b.left + b.width / 2, y: b.top + b.height / 2}; })()")
        if not r or "x" not in r:
            return False
        x, y = float(r["x"]), float(r["y"])
        rpc(ws, "Input.dispatchMouseEvent", {"type": "mouseMoved", "x": x, "y": y,
                                             "button": "none", "buttons": 0})
        time.sleep(random.uniform(0.04, 0.10))
        rpc(ws, "Input.dispatchMouseEvent", {"type": "mousePressed", "x": x, "y": y,
                                             "button": "left", "buttons": 1,
                                             "clickCount": 1})
        time.sleep(random.uniform(0.05, 0.13))
        rpc(ws, "Input.dispatchMouseEvent", {"type": "mouseReleased", "x": x, "y": y,
                                             "button": "left", "buttons": 0,
                                             "clickCount": 1})
        return True

    def os_click_expr(expr):
        # trusted first, and verify it actually landed before believing it
        try:
            before = ev(ws, "(window.__beh||{}).clickT||0") or 0
            if cdp_click(expr):
                time.sleep(0.18)
                after = ev(ws, "(window.__beh||{}).clickT||0") or 0
                if after > before:
                    time.sleep(0.2)
                    return True
                print("  [click] trusted click did not register; JS fallback")
        except Exception as _e:
            print(f"  [click] cdp click failed: {type(_e).__name__}")
        # last resort only: the untrusted path that used to be the first choice
        try:
            ok = ev(ws, "(() => { const e = " + expr + "; if (!e) return false;"
                        " e.scrollIntoView({block:'center'}); e.click(); return true; })()")
            if ok:
                time.sleep(0.4)
                return True
        except Exception:
            pass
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

    def os_click_btn(regex, submit=False):
        try:
            w32._submit_next = submit
        except Exception:
            pass
        # note: buttons inside a fixed-position wizard overlay have offsetParent
        # === null, so test real geometry instead of the offsetParent flag
        return os_click_expr(f"""
            (() => {{
              const shown = e => {{ const b = e.getBoundingClientRect();
                                   return b.width > 0 && b.height > 0; }};
              return Array.from(document.querySelectorAll('button,[role=button]'))
                .filter(b => shown(b) && !b.disabled
                         && b.getAttribute('aria-disabled') !== 'true')
                .find(b => /{regex}/i.test(((b.innerText||'').trim()) + ' '
                                           + (b.getAttribute('aria-label')||'')));
            }})()
        """)

    # --- randomly unique identity per signup (env can override any field)
    # --- identity lexicons -------------------------------------------------
    # The old formula was 30 adjectives x 30 nouns x 6 digits. With 107k accounts
    # every pair appeared ~120 times and every name had the same shape, which is
    # not a population you can sample from a real signup flow. The sample set of
    # real handles is: bare words, transliterated first names, 1-4 digit
    # suffixes, keyboard mash, underscores, and the occasional ALLCAPS.
    FIRST = [
        # Slavic / RU transliterations
        "Danil", "Danila", "Serega", "Sergey", "Maks", "Maksim", "Nikita", "Artem",
        "Artyom", "Egor", "Kirill", "Dima", "Dmitry", "Vanya", "Ivan", "Kolya",
        "Nikolay", "Sasha", "Pasha", "Pavel", "Roma", "Roman", "Slava", "Vyacheslav",
        "Timur", "Ruslan", "Ilya", "Stepan", "Vadim", "Denis", "Anton", "Andrey",
        "Alexey", "Aleksey", "Mikhail", "Oleg", "Igor", "Yuri", "Boris", "Gleb",
        "Lev", "Matvey", "Arseniy", "Georgiy", "Grigory", "Konstantin", "Vladimir",
        "Vasily", "Fedor", "Taras", "Bogdan", "Zakhar", "Rodion", "Savva",
        "Miroslav", "Yaroslav", "Svyatoslav", "Vlad", "Stanislav", "Valera",
        "Valentin", "Vitaly", "Arkady", "Eduard", "Rinat", "Marat", "Rustam",
        "Zhenya", "Evgeny", "Semyon", "Trofim", "Prokhor", "Ilya", "German",
        # English / international
        "Jack", "Liam", "Noah", "Ethan", "Mason", "Lucas", "Oliver", "Elijah",
        "James", "Benjamin", "Henry", "Alexander", "Daniel", "Matthew", "Samuel",
        "David", "Joseph", "Carter", "Owen", "Wyatt", "John", "Luke", "Jayden",
        "Dylan", "Grayson", "Leo", "Isaac", "Gabriel", "Julian", "Mateo",
        "Anthony", "Jaxon", "Lincoln", "Joshua", "Christopher", "Andrew",
        "Theodore", "Caleb", "Ryan", "Asher", "Nathan", "Thomas", "Marcus",
        "Felix", "Oscar", "Hugo", "Milo", "Arlo", "Ezra", "Silas", "Jasper",
        # female
        "Anna", "Maria", "Sofia", "Anastasia", "Daria", "Polina", "Alina",
        "Ksenia", "Vera", "Nadezhda", "Olga", "Elena", "Irina", "Svetlana",
        "Tatyana", "Yulia", "Natalia", "Ekaterina", "Viktoria", "Milana",
        "Arina", "Varvara", "Vasilisa", "Ulyana", "Zlata", "Eva", "Mia", "Emma",
        "Olivia", "Ava", "Sophia", "Isabella", "Charlotte", "Amelia", "Harper",
        "Evelyn", "Abigail", "Emily", "Ella", "Liz", "Elizabeth", "Camila",
        "Luna", "Scarlett", "Aria", "Chloe", "Penelope", "Layla", "Mila",
        "Nora", "Hazel", "Lily", "Ellie", "Violet", "Aurora", "Stella",
        "Vanessa", "Melissa", "Veronika", "Kristina", "Marina", "Larisa",
    ]
    WORD = [
        "Shop", "Store", "Boost", "Market", "Trade", "Seller", "Buyer", "Accs",
        "Account", "Games", "Play", "Farm", "Drop", "Skin", "Skins", "Crate",
        "Sword", "Blade", "Gun", "Shot", "Snipe", "Beast", "Fire", "Storm",
        "Ice", "Night", "Dark", "Light", "Shadow", "Ghost", "Wolf", "Bear",
        "Fox", "Lion", "Crow", "Raven", "Hawk", "Shark", "Snake", "Viper",
        "Dragon", "Knight", "King", "Queen", "Lord", "Boss", "Chief", "Master",
        "Legend", "Hero", "Titan", "Comet", "Star", "Moon", "Sky", "Cloud",
        "Rain", "Snow", "Wind", "Stone", "Iron", "Steel", "Gold", "Silver",
        "Coin", "Cash", "Clash", "Rush", "Flash", "Blaze", "Frost", "Spark",
        "Bullet", "Rocket", "Turbo", "Nitro", "Pixel", "Cyber", "Retro", "Neon",
        "Vibe", "Wave", "Beat", "Sound", "Music", "Dance", "Pixel", "Craft",
        "Build", "Block", "Cube", "Portal", "Quest", "Raid", "Loot", "Chest",
        "Key", "Gate", "Path", "Ride", "Car", "Moto", "Speed", "Drift", "Race",
        "Track", "Street", "City", "Home", "Base", "Camp", "Nest", "Cave",
        "Rock", "Peak", "Hill", "Vale", "Bay", "Cove", "Reef", "Tide", "Surf",
        "Sail", "Ship", "Boat", "Port", "Bridge", "Tower", "Wall", "Fort",
        "Throne", "Crown", "Gem", "Ruby", "Opal", "Jade", "Onyx", "Pearl",
        "Amber", "Crystal", "Prism", "Glass", "Mirror", "Steam", "Echo",
        "Signal", "Static", "Pulse", "Drift", "Flux", "Orbit", "Nova", "Apex",
        "Prime", "Core", "Vault", "Cache", "Link", "Node", "Grid", "Mesh",
        "Havoc", "Fury", "Rage", "Calm", "Zen", "Aura", "Soul", "Mind",
        "Dream", "Idea", "Logic", "Math", "Code", "Byte", "Chip", "Wire",
    ]
    _MASH_V = "aeiouy"
    _MASH_C = "bcdfghjklmnpqrstvwxz"

    def _mash(n=None):
        """Keyboard-mash handle: consonant-heavy, occasional caps and underscore."""
        n = n or _r.randint(5, 10)
        out = []
        for i in range(n):
            src = _MASH_C if (i % 2 == 0 and _r.random() < 0.75) else _MASH_V
            ch = _r.choice(src)
            if _r.random() < 0.12:
                ch = ch.upper()
            out.append(ch)
        if _r.random() < 0.15 and len(out) > 3:
            out.insert(_r.randint(1, len(out) - 1), "_")
        return "".join(out)

    def rand_password(min_len=9):
        """Varied password shapes. A fixed 12-char letters+digits+symbol string is
        itself a signature, and Roblox password rules only need length."""
        import string as _s
        style = _r.choices(["alnum", "worddigits", "wordsym", "randsym", "capsdigits"],
                           [32, 26, 20, 14, 8])[0]
        if style == "alnum":
            n = _r.randint(9, 14)
            core = [_r.choice(_s.ascii_letters), _r.choice(_s.digits)]
            core += [_r.choice(_s.ascii_letters + _s.digits) for _ in range(n - 2)]
            _r.shuffle(core)
            pw = "".join(core)
        elif style == "worddigits":
            pw = _r.choice(WORD).lower() + str(_r.randint(100, 9999))
        elif style == "wordsym":
            pw = (_r.choice(WORD) + _r.choice(["!", "@", "#", "_", "."]) +
                  str(_r.randint(100, 9999)))
        elif style == "randsym":
            n = _r.randint(10, 15)
            core = [_r.choice(_s.ascii_letters), _r.choice(_s.digits),
                    _r.choice("!@#$%^&*")]
            core += [_r.choice(_s.ascii_letters + _s.digits) for _ in range(n - 3)]
            _r.shuffle(core)
            pw = "".join(core)
        else:
            pw = _r.choice(WORD).upper() + str(_r.randint(100, 9999))
        # Roblox needs >= 8; a short "Word12" would be rejected at the password step
        while len(pw) < max(8, min_len):
            pw += _r.choice(_s.digits)
        return pw[:20]

    MONTHS = ["January", "February", "March", "April", "May", "June", "July",
              "August", "September", "October", "November", "December"]
    b_month = os.environ.get("SIGNUP_MONTH") or _r.choice(MONTHS)
    b_day = os.environ.get("SIGNUP_DAY") or f"{_r.randint(1, 28):02d}"
    b_year = os.environ.get("SIGNUP_YEAR") or str(_r.randint(1990, 2005))

    # --- name pre-check: ask Roblox's own validator BEFORE typing, so a window
    # is not spent on a name that is already taken or not allowed. Only for
    # generated names (SIGNUP_USER bypasses it). Fails OPEN, always.
    def _name_ok(nm):
        """(ok, why). Any error/timeout/non-200/odd body -> accept and go on.
        A network exception (SSLError, ConnectionError, Timeout...) is retried ONCE after a
        short pause; an HTTP status is never retried."""
        try:
            import datetime as _dt
            bd = _dt.datetime.strptime(
                f"{b_month} {b_day} {b_year}", "%B %d %Y").strftime(
                    "%Y-%m-%dT00:00:00.000Z")
        except Exception as exc:
            return True, type(exc).__name__
        why = "error"
        for _try in range(2):
            try:
                _sess = requests.Session()
                _sess.trust_env = False          # ignore any phantom system proxy
                r = _sess.get("https://auth.roblox.com/v1/usernames/validate",
                              params={"Username": nm, "Birthday": bd,
                                      "Context": "Signup"}, timeout=6)
                if r.status_code != 200:
                    return True, f"http {r.status_code}"
                code = r.json().get("code")
                if not isinstance(code, int):
                    return True, "no code"
                return code == 0, f"code {code}"
            except Exception as exc:
                why = type(exc).__name__
                if _try == 0:
                    time.sleep(1.0)
        return True, why

    # --- name templates ------------------------------------------------------
    # Real populations are dominated by a few shapes. Weights follow the sample
    # set: name+digits and word+word are most common, keyboard mash is a real
    # minority (~12%), underscores ~8%, ALLCAPS and all-lowercase ~7% each.
    # Roblox usernames allow A-Z a-z 0-9 _ only (3-20 chars) - no hyphens, which
    # is why the sample's hyphenated handles are display names, not usernames.
    _BAD_DIGITS = ("69", "420", "911", "187", "1488", "0764", "14835")

    def _digits(k=None):
        # Short suffixes are exhausted: "Georgiy789" and "GunShot7788" both come
        # back code 1 (already in use) on Roblox today, and an attempt that burns
        # its pre-checks ends up submitting a taken name, which the form rejects.
        # Real accounts in the sample carry 4-9 digit suffixes (Agress262727,
        # Nikita24141344, Sanek282828388382), so bias long and sometimes mix a
        # letter in, which multiplies the space for the same look.
        k = k or _r.choices([2, 3, 4, 5, 6, 7], [1, 2, 4, 4, 3, 2])[0]
        while True:
            s = "".join(_r.choice("0123456789") for _ in range(k))
            if s[0] == "0":
                continue
            if any(b in s for b in _BAD_DIGITS):
                continue
            if _r.random() < 0.22:
                s += _r.choice(string.ascii_lowercase)
            return s

    def _gen_name(attempt=0):
        for _ in range(40):
            if attempt >= 3:
                # After a few rejections the human-shaped space is clearly
                # contested, so switch to shapes that are still free.
                style = _r.choices(["mash", "word", "name"], [60, 25, 15])[0]
            else:
                style = _r.choices(
                    ["name", "ww", "word", "nameword", "mash", "under", "wwd",
                     "caps", "lower"],
                    [18, 14, 14, 12, 12, 8, 8, 7, 7])[0]
            f = _r.choice(FIRST)
            w1, w2 = _r.choice(WORD), _r.choice(WORD)
            if style == "name":
                nm = f + _digits()
            elif style == "ww":
                if w1 == w2:
                    continue
                nm = w1 + w2
            elif style == "word":
                nm = w1 + _digits()
            elif style == "nameword":
                nm = f + w2
            elif style == "mash":
                nm = _mash()
            elif style == "under":
                nm = _r.choice([f, w1]) + "_" + _r.choice([w2, _digits()])
            elif style == "wwd":
                nm = w1 + w2 + _digits(2)
            elif style == "caps":
                nm = (w1 + w2).upper()[:16] + _digits(2)
            else:
                nm = (w1.lower() + w2.lower())[:14] + _digits()
            nm = nm.strip("_")
            if not (3 <= len(nm) <= 20):
                continue
            if "__" in nm or nm[0].isdigit():
                continue
            if not all(c.isalnum() or c == "_" for c in nm):
                continue
            if any(b in nm for b in _BAD_DIGITS):
                continue
            return nm
        return _r.choice(FIRST) + _digits(4)

    user = os.environ.get("SIGNUP_USER") or ""
    if not user:
        user = _gen_name()
        _codes, _skip = [], None
        for _ in range(8):
            _ok, _why = _name_ok(user)
            if _ok:
                if _why != "code 0":
                    _skip = _why
                break
            _codes.append(_why.replace("code ", ""))
            user = _gen_name(len(_codes))
        if _codes:
            print(f"name pre-check: replaced {len(_codes)} name(s) "
                  f"(codes {', '.join(_codes)})")
        elif _skip:
            print(f"name pre-check: skipped ({_skip})")
        else:
            print("name pre-check: replaced 0 name(s) (valid first try)")

    pwd = os.environ.get("SIGNUP_PASSWORD") or rand_password()
    b_gender = os.environ.get("SIGNUP_GENDER") or _r.choice(["Male", "Female"])
    print(f"identity: {user} / pwd {len(pwd)} chars / "
          f"{b_month} {b_day} {b_year} / {b_gender} / same_as_user={pwd.lower() == user.lower()}")

    def _shape(s):
        s = s or ""
        return f"{len(s)}:{s[:2]}..{s[-2:]}" if len(s) > 4 else f"{len(s)}:{s}"

    def _fields(tag):
        try:
            u = ev(ws, "(document.getElementById('signup-username')||{}).value || ''") or ""
            p = ev(ws, "(document.getElementById('signup-password')||document.getElementById('signup-v2-password')||{}).value || ''") or ""
            print(f"  [fields:{tag}] user={_shape(u)} pwd={_shape(p)} "
                  f"want_user={_shape(user)} want_pwd={_shape(pwd)}")
        except Exception as exc:
            print(f"  [fields:{tag}] failed {type(exc).__name__}")

    def _set_value(el_id, text):
        """Write a value the React-way: native setter + input/change events."""
        js = ("(() => { const el = document.getElementById(" + repr(el_id) + ");"
              " if (!el) return '';"
              " const d = Object.getOwnPropertyDescriptor(Object.getPrototypeOf(el), 'value')"
              " || Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value');"
              " d.set.call(el, " + repr(text) + ");"
              " el.dispatchEvent(new Event('input', {bubbles:true}));"
              " el.dispatchEvent(new Event('change', {bubbles:true}));"
              " return el.value; })()")
        return ev(ws, js) or ""

    def cookie_now():
        try:
            c = rpc(ws, "Network.getCookies",
                    {"urls": ["https://www.roblox.com/"]}).get("cookies", [])
            return next((ck["value"] for ck in c
                         if ck["name"] == ".ROBLOSECURITY"), None)
        except Exception:
            return None

    # After the submit click a success has its cookie within ~10s (total attempt
    # p90 is 43s including render and typing), so 75s is ~5x the real envelope.
    COOKIE_WAIT = int(os.environ.get("COOKIE_WAIT", "75"))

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

    def hold_challenge():
        """True when the PX 'hold the button / verify you are human' prompt is
        actually up and blocking. Requires the widget to be visible AND its
        wording present, so a hidden/stale container cannot abandon a good
        attempt. Waiting it out only burns the timeout and loses the attempt
        anyway, so the runner is told to recycle this window now.

        Create a file named px_hold_off next to the driver to disable this
        without restarting the fleet (A/B toggle)."""
        try:
            if os.path.exists("px_hold_off"):
                return False
        except Exception:
            pass
        try:
            return ev(ws, """(() => {
              const px = document.querySelector('#px-captcha');
              if (!px) return false;
              const r = px.getBoundingClientRect();
              const cs = getComputedStyle(px);
              const vis = r.width > 40 && r.height > 40 &&
                          cs.display !== 'none' && cs.visibility !== 'hidden' &&
                          !/hidden/.test(px.className || '');
              if (!vis) return false;
              const t = ((document.body && document.body.innerText) || '').toLowerCase();
              const own = px.innerText ? px.innerText.toLowerCase() : '';
              return /hold|verify you are human|are you a human/.test(t + ' ' + own)
                     || !!px.querySelector('iframe');
            })()""") is True
        except Exception:
            return False

    def _hold_rect():
        try:
            r = ev(ws, """(() => {
              const px = document.querySelector('#px-captcha');
              if (!px) return null;
              // the pressable control lives inside the cross-origin px iframe,
              // not the container: aim at the iframe's own box
              const fr = px.querySelector('iframe');
              const el = (fr && fr.getBoundingClientRect().width > 40) ? fr : px;
              const b = el.getBoundingClientRect();
              if (b.width < 40 || b.height < 40) return null;
              return JSON.stringify({x: Math.round(b.left + b.width / 2),
                                     y: Math.round(b.top + b.height / 2),
                                     w: Math.round(b.width),
                                     h: Math.round(b.height),
                                     tag: el.tagName});
            })()""")
            return json.loads(r) if r else None
        except Exception:
            return None

    def _hold_probe():
        """Describe what is actually on screen when a hold is detected.

        _hold_rect looks for #px-captcha, but the detector that reports "hold"
        can match a widget rendered elsewhere, and then the rect is missing and
        no press ever happens. This records the real DOM so the target is chosen
        from evidence instead of a guess."""
        try:
            r = ev(ws, """(() => {
              const out = [];
              const push = (el, why) => { try {
                const b = el.getBoundingClientRect();
                out.push({t: el.tagName, why: why, id: String(el.id||'').slice(0,30),
                          cls: String(el.className||'').slice(0,30),
                          x: Math.round(b.left), y: Math.round(b.top),
                          w: Math.round(b.width), h: Math.round(b.height),
                          src: String(el.src||'').slice(0,70)});
              } catch(e) {} };
              document.querySelectorAll('iframe').forEach(f => push(f,'iframe'));
              document.querySelectorAll('[id*=px],[id*=captcha],[class*=px],[class*=captcha]')
                      .forEach(e => push(e,'named'));
              return JSON.stringify({c: out.slice(0,14),
                txt: (document.body.innerText||'').replace(/\\s+/g,' ').slice(0,160)});
            })()""")
            return json.loads(r) if r else None
        except Exception:
            return None

    def _hlog(msg):
        """Append hold outcomes to a file that survives slot-log rotation.

        The per-slot driver log is truncated on every attempt, so a hold that
        failed at 03:12 was already gone by the time anyone looked. This is the
        only durable record of what the press did."""
        try:
            with open("hold_events.log", "a", encoding="utf-8") as f:
                f.write(f"{time.strftime('%m-%d %H:%M:%S')} slot={os.environ.get('WV2_PORT','?')} {msg}\n")
        except Exception:
            pass

    def try_solve_hold():
        """Satisfy the hold prompt instead of failing the attempt.

        This is the difference between 'abort and hope the next window is lucky'
        and actually clearing the gate, which is what raises accounts/hour on
        fixed hardware (the objective), not attempts/hour."""
        r = _hold_rect()
        if not r:
            pr = _hold_probe()
            _hlog("rect_missing probe=" + (json.dumps(pr)[:700] if pr else "none"))
            cand = None
            for c in (pr or {}).get("c", []):
                if c.get("why") == "iframe" and c.get("w", 0) > 200 and c.get("h", 0) > 100:
                    cand = c
                    break
            if not cand:
                _hlog("no fallback candidate -> treated as already cleared")
                return True                      # nothing on screen to press
            r = {"x": cand["x"] + cand["w"] // 2, "y": cand["y"] + cand["h"] // 2,
                 "w": cand["w"], "h": cand["h"], "tag": cand["t"]}
            _hlog(f"fallback iframe {r['w']}x{r['h']} at ({r['x']},{r['y']})")
        secs = random.uniform(6.0, 7.5)          # the join flow cleared PX at ~6s;
                                                 # over-holding past completion reads
                                                 # as a machine and returns "try again"
        print(f"  [px] hold on {r['tag']} {r['w']}x{r['h']} at "
              f"({r['x']},{r['y']}) for {secs:.1f}s", flush=True)
        _hlog(f"detected {r['tag']} {r['w']}x{r['h']} at ({r['x']},{r['y']}) hold={secs:.1f}s")
        try:
            w32.hold_at(int(r["x"]), int(r["y"]), secs)
            _hlog("press_done")
        except Exception as e:
            print(f"  [px] hold failed {type(e).__name__}", flush=True)
            _hlog(f"press_failed {type(e).__name__}")
            return False
        for _ in range(10):
            time.sleep(1.0)
            if not hold_challenge():
                print("  [px] hold accepted -- challenge cleared", flush=True)
                _hlog("ACCEPTED")
                return True
        print("  [px] still up after hold", flush=True)
        _hlog("still_up")
        return False

    def install_sig_hook():
        """Record the status of the signup request from inside the page.

        The signup POST's outcome is the difference between 'this attempt is
        worth waiting for' and 'the server already said no'. Polling the DOM
        cannot see it, and CDP event handling in blocking mode drops events, so
        we wrap fetch/XHR once per page and keep the last few statuses.
        """
        try:
            return ev(ws, """(() => {
              if (window.__sigHooked) return 'already';
              window.__sigHooked = true;
              window.__sig = [];
              window.__sigAll = [];
              // Behaviour probe: a scripted client leaks itself through event
              // trust, focus and window geometry. Count what actually arrives.
              if (!window.__beh) {
                window.__beh = {click: 0, clickT: 0, down: 0, downT: 0, move: 0,
                                moveT: 0, key: 0, keyT: 0, inp: 0, inpT: 0,
                                focus: 0, blur: 0};
                const B = window.__beh;
                document.addEventListener('click', e => { B.click++; if (e.isTrusted) B.clickT++; }, true);
                document.addEventListener('pointerdown', e => { B.down++; if (e.isTrusted) B.downT++; }, true);
                document.addEventListener('mousemove', e => { B.move++; if (e.isTrusted) B.moveT++; }, true);
                document.addEventListener('keydown', e => { B.key++; if (e.isTrusted) B.keyT++; }, true);
                document.addEventListener('input', e => { B.inp++; if (e.isTrusted) B.inpT++; }, true);
                window.addEventListener('focus', () => { B.focus++; }, true);
                window.addEventListener('blur', () => { B.blur++; }, true);
              }
              const push = (u, s, m) => {
                try {
                  window.__sig.push({u: String(u).slice(0, 120), s: s});
                  if (window.__sigAll.length < 60)
                    window.__sigAll.push({u: String(u).slice(0, 160), s: s, m: m || ''});
                } catch (e) {}
              };
              const of = window.fetch;
              if (of) {
                window.fetch = function (...a) {
                  const u = (a[0] && a[0].url) ? a[0].url : a[0];
                  const _m = (a[1] && a[1].method) || (a[0] && a[0].method) || 'GET';
                  return of.apply(this, a).then(r => {
                    push(u, r.status, _m);
                    // keep the server's own words: a 4xx on signup/captcha says
                    // exactly why the attempt died, and status alone does not
                    if (r.status >= 400 && /signup|captcha|challenge/i.test(String(u))) {
                      try {
                        let h = [];
                        r.headers.forEach((v, k) => h.push(k + '=' + String(v).slice(0, 80)));
                        window.__sigHdrs = h.join(' | ').slice(0, 700);
                      } catch (e) {}
                      try {
                        r.clone().text().then(t => {
                          try { window.__sigBody = String(t).slice(0, 300); } catch (e) {}
                        }).catch(() => {});
                      } catch (e) {}
                    }
                    return r;
                  }).catch(e => { push(u, -1); throw e; });
                };
              }
              const oo = XMLHttpRequest.prototype.open;
              const os = XMLHttpRequest.prototype.send;
              XMLHttpRequest.prototype.open = function (m, u) { this.__u = u; this.__m = m; return oo.apply(this, arguments); };
              XMLHttpRequest.prototype.send = function () {
                this.addEventListener('loadend', () => {
                  try {
                    push(this.__u, this.status, this.__m);
                    if (this.status >= 400 && /signup|captcha|challenge/i.test(String(this.__u))) {
                      window.__sigHdrs = String(this.getAllResponseHeaders() || '').slice(0, 700);
                      window.__sigBody = String(this.responseText || '').slice(0, 300);
                    }
                  } catch (e) {}
                });
                return os.apply(this, arguments);
              };
              return 'hooked';
            })()""")
        except Exception:
            return None

    def signup_status():
        """Status of the most recent signup request seen in the page, or None."""
        try:
            r = ev(ws, """(() => {
              const a = (window.__sig || []).filter(e => /signup/i.test(e.u));
              return a.length ? JSON.stringify(a[a.length - 1]) : null;
            })()""")
            return json.loads(r) if r else None
        except Exception:
            return None

    _DOM_JS = None

    def dom_dump(tag="refusal"):
        """Read the rendered evidence element by element (tag, id, class, XPath,
        visibility, text) instead of one substring test over body.innerText.
        The response body and the rendered element are different evidence."""
        nonlocal_ok = True
        global _DOM_SRC
        try:
            if _DOM_SRC is None:
                with open(os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                       "dom_dump.js"), encoding="utf-8") as _f:
                    _DOM_SRC = _f.read()
            out = ev(ws, _DOM_SRC) or ""
            print(f"  [dom:{tag}] {out[:900]}", flush=True)
        except Exception as _e:
            print(f"  [dom:{tag}] failed {type(_e).__name__}: {str(_e)[:80]}", flush=True)

    def refusal_kind():
        """Read-only look at the page: 'puzzle', 'unknown_error' or ''."""
        try:
          return ev(ws, """(function(){
          var t = ((document.body && document.body.innerText) || '').toLowerCase();
          if (t.indexOf('unknown error occurred') >= 0) return 'unknown_error';
          if (t.indexOf('start puzzle') >= 0
              || t.indexOf('solve this challenge') >= 0) return 'puzzle';
          var v = Array.from(document.querySelectorAll('iframe')).filter(function(f){
            var r = f.getBoundingClientRect();
            if (r.width <= 10 || r.height <= 10) return false;
            var st = getComputedStyle(f);
            return !(st.display === 'none' || st.visibility === 'hidden');
          }).map(function(f){ return (f.src || '') + ' ' + (f.title || ''); })
            .join(' ').toLowerCase();
          if (/arkose|captcha|funcaptcha/.test(v)) return 'puzzle';
          return '';
        })()""") or ""
        except Exception:
            # a protocol error while the page navigates (e.g. after a successful
            # signup) must not kill the attempt: treat it as "no refusal seen"
            return ""

    def _hung():
        """Read-only: the form is still up but no visible submit button is enabled
        (greyed out, or replaced by a spinner) = Roblox never answered the click."""
        try:
            return bool(ev(ws, """(function(){
              if (!document.getElementById('signup-username')) return false;
              var b = Array.from(document.querySelectorAll('button')).filter(function(x){
                return x.offsetParent !== null
                    && /sign\\s*up|continue|add password|create|next|submit/i.test(x.innerText || '');
              });
              return !b.some(function(x){ return !x.disabled; });
            })()"""))
        except Exception:
            return False

    def wait_cookie_checked(secs, t0):
        """Cookie the moment it lands; or (None, kind) if Roblox refuses us."""
        for _ in range(max(1, secs // 2)):
            time.sleep(2)
            rob = cookie_now()
            if rob:
                return rob, ""
            if hold_challenge():
                # Not solvable: PX's hold prompt does not clear from synthetic
                # input, so a 12 s press attempt is pure wasted window time.
                # Abort at once and let the worker recycle the window.
                return None, "px_hold"
            # the page tells us the signup POST's verdict; a >=400 means the
            # server already refused, so waiting the full window is pointless
            _sig = signup_status()
            _code = 0
            if _sig:
                try:
                    _code = int(_sig.get("s") or 0)
                except Exception:
                    _code = 0
            if _code >= 400:
                _b = ev(ws, "window.__sigBody || ''") or ""
                _h = ev(ws, "window.__sigHdrs || ''") or ""
                _all = ev(ws, "(window.__sigAll||[]).slice(-14)"
                              ".map(x => (x.m||'') + ' ' + x.s + ' ' + String(x.u)"
                              ".replace(/\\?.*/, '')).join(' ;; ')") or ""
                print(f"  [sig] signup answered {_code} -> "
                      f"refused at +{time.time() - t0:.0f}s"
                      + (f" | body={_b[:200]}" if _b else "")
                      + (f" | hdrs={_h[:300]}" if _h else ""), flush=True)
                print(f"  [reqs] {_all[:900]}", flush=True)
                _kind = ""
                try:
                    from px_classify import classify as _pxc
                    _hd = {}
                    for _ln in str(_h or "").splitlines():
                        if ":" in _ln:
                            _k, _, _v = _ln.partition(":")
                            _hd[_k.strip().lower()] = _v.strip()
                    _d = _pxc(_hd, _b, _code)
                    _kind = _d.get("kind") or ""
                    print(f"  [px] kind={_kind} solvable={_d.get('solvable')} "
                          f"action={_d.get('action')} "
                          f"mode={_d.get('mode') or '-'} "
                          f"eligible={len(_d.get('eligible') or [])} "
                          f"spend={_d.get('price_hint')}", flush=True)
                    try:
                        with open("px_decisions.jsonl", "a", encoding="utf-8") as _f:
                            _f.write(json.dumps({"ts": time.time(), "code": _code,
                                                 **_d}, default=str) + "\n")
                    except Exception:
                        pass
                    try:
                        from px_classify import blockscript as _bsf
                        _bs = _bsf(_b)
                    except Exception:
                        _bs = ""
                    if _bs:
                        print(f"  [px] BLOCK_PAGE captured blockScript={_bs[:180]}",
                              flush=True)
                        try:
                            with open("px_blockpages.jsonl", "a", encoding="utf-8") as _f:
                                _f.write(json.dumps({"ts": time.time(), "url": _bs,
                                                     "src": "body", "code": _code}) + "\n")
                        except Exception:
                            pass
                except Exception as _e:
                    print(f"  [px] classify failed: {type(_e).__name__}", flush=True)
                dom_dump("after-403")
                dom_dump("after-403")
                return None, ("block" if _kind == "block" else "refused_%d" % _code)
            # NOTE: only a real status is actionable. Aborting when the signup
            # request has not appeared yet killed attempts that would have
            # succeeded (success fell to 38%), and status-0 aborts measured no
            # better, so a >=400 is the only reliable early exit here.
            _k = refusal_kind()
            if _k:
                return None, _k
        return None, ""

    def save_account(rob):
        print("\n.ROBLOSECURITY PRESENT -- ACCOUNT CREATED")
        open("rob_cookie.txt", "w").write(rob)
        line = f"{user}:{pwd}:{rob}"          # raw cookie, no prefix
        if __import__("os").environ.get("KEEP_CREATED", "0") == "1":
            with open("created.txt", "a", encoding="utf-8") as f:
                f.write(line + "\n")
        # Spool one file per account. The local host pulls these and deletes
        # them, so a rented box never keeps a readable backlog; the file is
        # closed immediately, so a concurrent pull cannot hit a lock.
        try:
            import os as _os, time as _t
            _sp = _os.path.join(_os.path.dirname(_os.path.abspath(__file__)), "out")
            _os.makedirs(_sp, exist_ok=True)
            _tag = _os.environ.get("STEALTH_TAG", "")
            _suffix = f"_{_tag}" if _tag else ""
            _fn = _os.path.join(_sp, f"{user}{_suffix}_{int(_t.time() * 1000)}.txt")
            with open(_fn, "w", encoding="utf-8") as _f:
                _f.write(f"C|{user}|{pwd}|{rob}\n")
        except Exception:
            pass
        print(f"saved {user} to created.txt")

    classic = classic_hint if classic_hint is not None else ev(
        ws, "!!document.getElementById('signup-password')")
    print(f"build: {'classic' if classic else 'wizard'}")
    install_sig_hook()   # capture the signup response status from here on

    def select_shown(sid):
        try:
            return ev(ws, f"""
                (() => {{
                  const host = document.getElementById('{sid}');
                  if (!host) return '?';
                  if (host.tagName === 'SELECT' && host.selectedOptions[0])
                    return host.selectedOptions[0].text;
                  const btn = host.querySelector('button[role=combobox], button');
                  const t = (btn ? btn.innerText : host.innerText) || '';
                  return t.replace(/\\u001f/g, '').trim().split('\\n')[0].slice(0,20);
                }})()
            """)
        except Exception:
            return '?'

    # 1) birthday
    # the wizard renders the form progressively: wait for the birthday widget
    for _w in range(25):
        if ev(ws, "!!document.getElementById('MonthDropdown')"):
            break
        time.sleep(1)
    else:
        print("  birthday widget never appeared")

    if classic:
        # NATIVE <select>: OS click + typeahead + Enter, then VERIFY; retry with
        # a single first-letter keypress; final fallback = native setter (the
        # submit itself stays OS-level, which is what PX scores).
        def classic_select(sid, want_text, want_value):
            val = None
            for mode in ("type", "key", "js"):
                if mode in ("type", "key"):
                    try:
                        if not os_click_expr(f"document.getElementById('{sid}')"):
                            return "no-trigger"
                    except Exception as e:
                        print(f"    {sid}: click error {type(e).__name__}, retrying")
                        time.sleep(1)
                        continue
                    w32.pause("short")
                    if mode == "type":
                        w32.type_text(want_text)
                    else:
                        w32.type_text(want_text[0])
                    w32.press_key(w32.VK_RETURN)
                    w32.pause("short")
                else:
                    ev(ws, f"""
                        (() => {{
                          const s = document.getElementById('{sid}');
                          const set = Object.getOwnPropertyDescriptor(
                              HTMLSelectElement.prototype, 'value').set;
                          set.call(s, '{want_value}');
                          s.dispatchEvent(new Event('change', {{bubbles:true}}));
                          return s.value;
                        }})()
                    """)
                    w32.pause("short")
                val = str(ev(ws, f"document.getElementById('{sid}').value"))
                if val == want_value:
                    return f"{mode} -> {select_shown(sid)!r}"
                w32.press_key(27)
                time.sleep(0.3)
            return f"FAILED (value={val!r}, shows {select_shown(sid)!r})"

        print(f"  MonthDropdown <- {b_month}: "
              f"{classic_select('MonthDropdown', b_month, b_month[:3])}")
        print(f"  DayDropdown <- {b_day}: "
              f"{classic_select('DayDropdown', b_day, b_day)}")
        print(f"  YearDropdown <- {b_year}: "
              f"{classic_select('YearDropdown', b_year, b_year)}")
    else:
        # Radix dropdown: click trigger, then POLL for the option leaf (the
        # portal can take a beat) and click it; retry the whole pick up to 3x.
        def pick_wizard(trig, want):
            # the widget is a DIV wrapping BUTTON[role=combobox]; click the button,
            # then the option leaves appear (their text may carry a U+001F marker)
            trigger_js = (f"(document.querySelector('#{trig} button[role=combobox]')"
                          f" || document.getElementById('{trig}'))")
            for attempt in range(4):
                ok_click = False
                for _w in range(10):                 # trigger may still render
                    ok_click = os_click_expr(trigger_js)
                    if ok_click:
                        break
                    time.sleep(1)
                if not ok_click:
                    continue
                for _ in range(8):
                    time.sleep(0.5)
                    r = os_rect(f"""
                      (() => {{
                        const want = '{want}'.toLowerCase();
                        const clean = s => (s || '').replace(/\\u001f/g, '').trim().toLowerCase();
                        const shown = e => {{
                          const b = e.getBoundingClientRect();
                          return b.width > 0 && b.height > 0;   // offsetParent is null in portals
                        }};
                        const cands = Array.from(document.querySelectorAll(
                            '[role=option], [role=menuitem], div, li, span'))
                          .filter(e => shown(e) && e.children.length === 0
                                    && clean(e.textContent) === want);
                        return cands[cands.length - 1] || null;
                      }})()
                    """)
                    if r:
                        w32.click_at(r["x"], r["y"])
                        break
                time.sleep(0.5)
                if want.lower() in str(select_shown(trig)).lower():
                    return f"picked (shows {select_shown(trig)!r})"
                w32.press_key(27)  # Esc closes a stray popup before retrying
                time.sleep(0.3)
            return f"FAILED (shows {select_shown(trig)!r})"

        def pick_wizard_js(trig, want):
            """Select via JS. The coordinate dance costs ~56s per field under
            Chrome/Xvfb (10s trigger wait + 8 option polls); this needs no mouse
            at all and is the reason the wizard path used to time out."""
            if FAITHFUL_SELECTS and _OS_INPUT and w32 is not None:
                # type-ahead: focus the native select and let real keystrokes
                # choose the option, so the change event is user-generated
                try:
                    _f = ev(ws, """(() => {
                      const host = document.getElementById('%s');
                      if (!host) return '';
                      const sel = host.tagName === 'SELECT' ? host : host.querySelector('select');
                      if (!sel) return '';
                      sel.focus();
                      return 'focused';
                    })()""" % trig)
                    if _f and "focused" in str(_f):
                        for _c in str(want)[:4]:
                            w32.press_key(ord(_c.upper()))
                            time.sleep(random.uniform(0.06, 0.13))
                        time.sleep(0.2)
                        shown = select_shown(trig)
                        if str(want).lower()[:2] in str(shown).lower():
                            print(f"  [faithful] {trig} by keys -> {shown!r}")
                            return f"set by keys (shows {shown!r})"
                        print(f"  [faithful] keys left {trig} at {shown!r}; using JS")
                    else:
                        print(f"  [faithful] select focus -> {_f!r}")
                except Exception as _e:
                    print(f"  [faithful] select keys failed: {type(_e).__name__}")
            r = ev(ws, """(() => {
              const host = document.getElementById('%s');
              if (!host) return 'no-host';
              const sel = host.tagName === 'SELECT' ? host : host.querySelector('select');
              if (sel) {
                const proto = Object.getPrototypeOf(sel);
                const d = Object.getOwnPropertyDescriptor(proto, 'value')
                       || Object.getOwnPropertyDescriptor(HTMLSelectElement.prototype, 'value');
                d.set.call(sel, %r);
                if (!sel.value) {
                  // month options carry numeric values, not names: match by text
                  const want = %r.toLowerCase();
                  const opt = Array.from(sel.options || []).find(o =>
                      (o.text || '').trim().toLowerCase() === want
                      || (o.text || '').trim().toLowerCase().slice(0, 3) === want.slice(0, 3));
                  if (opt) { sel.selectedIndex = opt.index; }
                }
                sel.dispatchEvent(new Event('input', {bubbles:true}));
                sel.dispatchEvent(new Event('change', {bubbles:true}));
                return 'select:' + sel.value;
              }
              const btn = host.querySelector('button[role=combobox]') || host;
              btn.click();
              return 'opened';
            })()""" % (trig, want, want))
            if not r or str(r).startswith("no-host"):
                return f"FAILED ({r})"
            if str(r).startswith("select:"):
                return f"set via select ({r})"
            for _ in range(10):
                time.sleep(0.4)
                ok = ev(ws, """(() => {
                  const want = %r.toLowerCase();
                  const clean = s => (s || '').replace(/\\u001f/g, '').trim().toLowerCase();
                  const shown = e => { const b = e.getBoundingClientRect();
                                       return b.width > 0 && b.height > 0; };
                  const cands = Array.from(document.querySelectorAll(
                      '[role=option],[role=menuitem],div,li,span'))
                    .filter(e => shown(e) && e.children.length === 0
                              && clean(e.textContent) === want);
                  const el = cands[cands.length - 1] || null;
                  if (el) { el.click(); return 'clicked'; }
                  return 'none';
                })()""" % want)
                if ok == "clicked":
                    return "clicked via JS"
            return f"FAILED (shows {select_shown(trig)!r})"

        for trig, want in (("MonthDropdown", b_month), ("DayDropdown", b_day),
                           ("YearDropdown", b_year)):
            print(f"  {trig} <- {want}: {pick_wizard_js(trig, want)}")
        w32.pause("short")
    w32.pause("medium")

    # 2) username -- OS click, select-all, OS type (retry: the first click can
    # land while the page is still laying out, leaving the field unfocused)
    uval = ""
    for attempt in range(3):
        os_click_expr("document.getElementById('signup-username')")
        w32.pause("short")
        w32.ctrl_a()
        w32.press_key(w32.VK_BACK)
        w32.type_text(user)
        w32.pause("short")
        uval = ev(ws, "document.getElementById('signup-username').value") or ""
        if uval and uval != user:
            # A click meant for this field can land on the neighbouring one, and
            # the fallbacks below then leave the wrong text here. Length alone
            # cannot prove the page holds OUR name, so compare the value.
            print(f"  username field held {uval!r}, not the generated name; rewriting")
            uval = ""
        if not uval:
            # the classic layout ignores synthetic key events; insertText fires a
            # real editing event that React accepts
            try:
                # a mouse click lands on the overlay, not the input (activeElement
                # stayed rbx-body); focus programmatically then insert the text
                ev(ws, "(() => { const u = document.getElementById('signup-username');"
                       " if (u) { u.focus(); u.select && u.select(); } return true; })()")
                time.sleep(0.2)
                if FAITHFUL:
                    try:
                        _cdp_type(ws, user)
                        time.sleep(0.2)
                    except Exception as _e:
                        print(f"  [faithful] key typing failed: {type(_e).__name__}")
                if not FAITHFUL:
                    rpc(ws, "Input.insertText", {"text": user})
                    time.sleep(0.4)
                uval = ev(ws, "document.getElementById('signup-username').value") or ""
                _act = ev(ws, "document.activeElement ? (document.activeElement.id || document.activeElement.tagName) : 'none'")
                print(f"  [dbg] after {'keys' if FAITHFUL else 'insertText'} value={uval!r} active={_act!r}")
                if not uval:
                    # React caches the value descriptor; the native prototype
                    # setter plus an input event is a fill React always accepts,
                    # and it needs no focus at all
                    try:
                        uval = ev(ws, "(() => { const el = document.getElementById('signup-username');"
                                      " if (!el) return '';"
                                      " const d = Object.getOwnPropertyDescriptor(Object.getPrototypeOf(el), 'value')"
                                      " || Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value');"
                                      " d.set.call(el, " + repr(user) + ");"
                                      " el.dispatchEvent(new Event('input', {bubbles:true}));"
                                      " el.dispatchEvent(new Event('change', {bubbles:true}));"
                                      " return el.value; })()") or ""
                        print(f"  [dbg] native setter -> {uval!r}")
                    except Exception as e:
                        print(f"  [dbg] setter failed {type(e).__name__}")
            except Exception:
                pass
        if uval:
            break
        print(f"  username attempt {attempt+1}: empty, retrying")
    print(f"username typed: {uval}")
    _fields("after_user")

    # 3) gender -- OS click on the random gender's control
    g = False
    for _try in range(8):
        # the control is a BUTTON wrapping a SPAN with the gender text; the JS
        # click on the button is what the page actually listens for
        g = ev(ws, """(() => {
          const w = %r.toLowerCase();
          const btns = Array.from(document.querySelectorAll('button,[role=button]'));
          const el = btns.find(b => (b.innerText || '').trim().toLowerCase() === w);
          if (!el) return false;
          el.scrollIntoView({block:'center'});
          el.click();
          return true;
        })()""" % b_gender) is True
        if g:
            break
        time.sleep(0.8)
    if not g:
        try:
            _rep = ev(ws, """(() => {
              const out = [];
              document.querySelectorAll('*').forEach(e => {
                const t = (e.innerText || '').trim();
                if (t === 'Male' || t === 'Female') {
                  out.push(e.tagName + '|role=' + (e.getAttribute('role') || '')
                    + '|aria=' + (e.getAttribute('aria-label') || '')
                    + '|dis=' + (e.disabled === true)
                    + '|ad=' + (e.getAttribute('aria-disabled') || '')
                    + '|cls=' + ((e.className || '').toString().slice(0, 40))
                    + '|html=' + e.outerHTML.slice(0, 160));
                }
              });
              return JSON.stringify(out.slice(0, 6));
            })()""")
            print("gender DOM:", str(_rep)[:900])
        except Exception as e:
            print("gender DOM dump failed:", type(e).__name__)
    print(f"gender {b_gender}: {'clicked' if g else 'not found'}")
    if not g:
        print("  buttons on page: " + str(ev(ws, """
            JSON.stringify(Array.from(document.querySelectorAll('button'))
              .map(b => (b.innerText||'').trim()).filter(Boolean))
        """)))
    w32.pause("medium")

    if classic:
        # 4-classic) password (OS), flip UA, Sign Up (OS) -- cookie checked
        # after EVERY final-step action (creation can land mid-pipeline)
        plen = 0
        for attempt in range(2):
            os_click_expr("document.getElementById('signup-password')")
            w32.pause("short")
            w32.ctrl_a()
            w32.press_key(w32.VK_BACK)
            w32.type_text(pwd)
            w32.pause("short")
            _fields("after_pwd_os")
            # The OS click meant for the password box can land on the username
            # input: that box is then cleared and the PASSWORD is typed into it,
            # so both fields end up holding the password and Roblox answers
            # "Password shouldn't match username". Put the name back first.
            u_now = ev(ws, "document.getElementById('signup-username').value") or ""
            if u_now != user:
                _set_value("signup-username", user)
                u_now = ev(ws, "document.getElementById('signup-username').value") or ""
                print(f"  username restored after stray click: {u_now == user}")
                _fields("after_user_repair")
            pval = ev(ws, "document.getElementById('signup-password').value") or ""
            if pval and pval != pwd:
                # The click that should focus the password box can land on the
                # username input instead; the username then ends up typed here
                # and a length check happily accepts it, after which Roblox
                # rejects the submit with "Password shouldn't match username".
                print(f"  password field held {len(pval)} chars of foreign text; rewriting")
                pval = ""
            plen = len(pval)
            if not plen:
                try:
                    ev(ws, "(() => { const u = document.getElementById('signup-password');"
                           " if (u) { u.focus(); u.select && u.select(); } return true; })()")
                    time.sleep(0.2)
                    if FAITHFUL:
                        try:
                            _cdp_type(ws, pwd)
                            time.sleep(0.2)
                        except Exception as _e:
                            print(f"  [faithful] password keys failed: {type(_e).__name__}")
                    if not FAITHFUL:
                        rpc(ws, "Input.insertText", {"text": pwd})
                        time.sleep(0.4)
                    _v = ev(ws, "document.getElementById('signup-password').value") or ""
                    plen = len(_v) if _v == pwd else 0
                except Exception:
                    pass
            if not plen:
                # last resort: the React-native setter, which needs no focus
                try:
                    _v = ev(ws, "(() => { const el = document.getElementById('signup-password');"
                                " if (!el) return '';"
                                " const d = Object.getOwnPropertyDescriptor(Object.getPrototypeOf(el), 'value')"
                                " || Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value');"
                                " d.set.call(el, " + repr(pwd) + ");"
                                " el.dispatchEvent(new Event('input', {bubbles:true}));"
                                " el.dispatchEvent(new Event('change', {bubbles:true}));"
                                " return el.value; })()") or ""
                    plen = len(_v) if _v == pwd else 0
                except Exception:
                    pass
            if plen:
                break
            print(f"  password attempt {attempt+1}: still {plen} chars, retrying")
        print(f"password typed: {plen} chars")
        if not plen:
            print("  password field stayed empty; abandoning this window")
            return 3
        # final gate: both fields must hold exactly what we generated, or the
        # submit is guaranteed to bounce with "Password shouldn't match username"
        _u = ev(ws, "document.getElementById('signup-username').value") or ""
        _p = ev(ws, "document.getElementById('signup-password').value") or ""
        if _u != user:
            _set_value("signup-username", user)
            _u = ev(ws, "document.getElementById('signup-username').value") or ""
        if _p != pwd:
            _set_value("signup-password", pwd)
            _p = ev(ws, "document.getElementById('signup-password').value") or ""
        if _u != user or _p != pwd:
            print(f"  identity not settled (user_ok={_u == user}, pwd_ok={_p == pwd}); abandoning window")
            return 3
        _fields("pre_submit")
        rob = wait_cookie(6)
        if rob:
            save_account(rob)
            return 0
        # capture the submit button BEFORE the UA flip: the app-UA page is a stub,
        # so the element (and its rect) is gone the moment we switch identity
        submit_expr = ("Array.from(document.querySelectorAll('button'))"
                       ".find(b => /^sign\\s*up$/i.test((b.innerText||'').trim()))")
        submit_rect = os_rect(submit_expr)
        try:
            import fingerprint as _fpm
            rpc(ws, "Network.setUserAgentOverride", {"userAgent": _FP_UA or CHROME_UA,
                "userAgentMetadata": _fpm._ua_metadata(_FP_UA or CHROME_UA)})
        except Exception:
            rpc(ws, "Network.setUserAgentOverride", {"userAgent": _FP_UA or CHROME_UA})
        print("UA re-asserted (same as session start)")
        print_beh(ws, "pre-submit")
        # a token set on the wrong domain, or never elevated, looks the same
        # from outside: record the inventory (names/domains only, no values)
        try:
            _ck = rpc(ws, "Network.getAllCookies") or {}
            _names = ["%s@%s%s" % (_c.get("name"), _c.get("domain"),
                                   "|S" if _c.get("secure") else "")
                      for _c in (_ck.get("cookies") or [])]
            print(f"  [cookies] {len(_names)}: " + ", ".join(_names[:20]), flush=True)
        except Exception as _e:
            print(f"  [cookies] failed: {type(_e).__name__}", flush=True)
        w32.pause("short")
        if FAITHFUL:
            # behave like someone re-reading the form before submitting
            try:
                import win32_input as _w32os
                _w32os.wheel(-2 if random.random() < 0.5 else 2)
                time.sleep(random.uniform(0.5, 1.1))
                _w32os.move_to(random.randint(300, 720), random.randint(160, 430))
                time.sleep(random.uniform(0.5, 1.5))
                print("  [faithful] scroll + dwell before submit")
            except Exception as _e:
                print(f"  [faithful] dwell failed: {type(_e).__name__}")
        install_sig_hook()   # a reload may have replaced window.fetch
        if submit_rect:
            w32.click_at(submit_rect["x"], submit_rect["y"])
            ok = True
        else:
            ok = os_click_btn("sign\\s*up", submit=True)
        print(f"Sign Up -> OS click: {ok}")
        _t_click = time.time()
        rob, _ref = wait_cookie_checked(SUBMIT_WAIT, _t_click)
        if rob:
            save_account(rob)
            return 0
        if _ref == "silent_block":
            print(f"submit swallowed (no signup request) at "
                  f"+{time.time() - _t_click:.0f}s -> recycling window")
            return 1
        if _ref == "px_hold":
            print(f"px hold challenge up at +{time.time() - _t_click:.0f}s"
                  " -> pressing it instead of dropping the window", flush=True)
            _hlog(f"submit_returned_px_hold after {time.time() - _t_click:.0f}s")
            if try_solve_hold():
                print("hold cleared; waiting for the signup answer", flush=True)
                rob, _ref2 = wait_cookie_checked(SUBMIT_WAIT, time.time())
                if rob:
                    save_account(rob)
                    return 0
                print(f"hold cleared but no cookie (ref={_ref2}) -> recycling")
                return 1
            print("hold not cleared -> recycling this window")
            return 1
        if _ref:
            print(f"refusal screen detected: {_ref} at "
                  f"+{time.time() - _t_click:.0f}s; ending attempt")
            return 1
        if _hung():
            print(f"no answer +{time.time() - _t_click:.0f}s after the click "
                  "(form up, submit button greyed out or spinning); ending attempt")
            return 1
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
            os_click_btn(submit_re := "sign\\s*up", submit=True)
            rob = wait_cookie(COOKIE_WAIT, quiet=False)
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
            _pwv = ev(ws, "(document.getElementById('signup-v2-password')||{}).value || ''") or ""
            # only OUR password counts; anything else means a stray click put
            # foreign text (usually the username) into the box
            pw = len(_pwv) if _pwv == pwd else 0
            body_l = str(ev(ws, "document.body.innerText.toLowerCase()"))
            # the password screen is identified by its heading, not by the
            # collapsed placeholder input that exists on step 1 too
            pw_screen = "choose how you sign in" in body_l
            cont = ev(ws, """
                (() => {
                  const shown = e => { const b = e.getBoundingClientRect();
                                       return b.width > 0 && b.height > 0; };
                  const bs = Array.from(document.querySelectorAll('button,[role=button]'))
                    .filter(b => shown(b));
                  const lab = b => ((b.innerText||'').trim() + ' ' + (b.getAttribute('aria-label')||''));
                  const c = bs.find(b => /\\bcontinue\\b/i.test(lab(b)));
                  return c ? !(c.disabled || c.getAttribute('aria-disabled') === 'true') : null;
                })()
            """)
            if pw == 0 and pw_screen:
                # password screen FIRST: an enabled Continue also exists here
                # (collapsed), so checking cont before this burned 14 clicks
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
                _nv = ev(ws, "document.getElementById('signup-v2-password').value || ''") or ""
                now = len(_nv) if _nv == pwd else 0
                if not now:
                    # same problem as the username field: synthetic keys do not
                    # reach this React input, so focus + insertText, then the
                    # native setter as the last resort
                    try:
                        ev(ws, "(() => { const p = document.getElementById('signup-v2-password');"
                               " if (p) { p.focus(); p.select && p.select(); } return true; })()")
                        time.sleep(0.2)
                        if FAITHFUL:
                            try:
                                _cdp_type(ws, pwd)
                                time.sleep(0.2)
                            except Exception as _e:
                                print(f"  [faithful] v2 password keys failed: {type(_e).__name__}")
                        if not FAITHFUL:
                            rpc(ws, "Input.insertText", {"text": pwd})
                            time.sleep(0.3)
                        _nv = ev(ws, "document.getElementById('signup-v2-password').value || ''") or ""
                        now = len(_nv) if _nv == pwd else 0
                    except Exception:
                        pass
                if not now:
                    try:
                        _nv = ev(ws, "(() => { const el = document.getElementById('signup-v2-password');"
                                     " if (!el) return '';"
                                     " const d = Object.getOwnPropertyDescriptor(Object.getPrototypeOf(el), 'value')"
                                     " || Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value');"
                                     " d.set.call(el, " + repr(pwd) + ");"
                                     " el.dispatchEvent(new Event('input', {bubbles:true}));"
                                     " return el.value; })()") or ""
                        now = len(_nv) if _nv == pwd else 0
                    except Exception:
                        pass
                print(f"catch-up[{attempt}]: pw step -> field holds {now} chars")
                rob = wait_cookie(6)
                if rob:
                    save_account(rob)
                    return 0
                continue
            if pw == 0 and cont:
                ok = os_click_btn("\\bcontinue\\b")
                print(f"catch-up[{attempt}]: Continue -> OS click: {ok}")
                w32.pause("medium")
                continue
            if pw > 0 and not final_fired:
                # password filled: OS click Add password, flip UA, final Continue
                ok = os_click_btn("add\\s*password", submit=True)
                print(f"catch-up[{attempt}]: Add password -> OS click: {ok}")
                w32.pause("short")
                rob = wait_cookie(20, quiet=False)
                if rob:
                    save_account(rob)
                    return 0
                w32.pause("medium")
                # capture every enabled button BEFORE the UA flip (the app-UA page
                # is a stub) and pick the submit-ish one by text after the flip
                buttons = ev(ws, """
                  JSON.stringify(Array.from(document.querySelectorAll('button'))
                    .filter(b => !b.disabled && b.offsetParent !== null)
                    .map(b => { const r = b.getBoundingClientRect();
                      return {t: (b.innerText||'').trim(),
                              d: (b.getAttribute('data-testid')||''),
                              a: (b.getAttribute('aria-label')||''),
                              x: Math.round(r.x + r.width/2),
                              y: Math.round(r.y + r.height/2)}; }))
                """) or "[]"
                try:
                    import fingerprint as _fpm
                    rpc(ws, "Network.setUserAgentOverride", {"userAgent": _FP_UA or CHROME_UA,
                        "userAgentMetadata": _fpm._ua_metadata(_FP_UA or CHROME_UA)})
                except Exception:
                    rpc(ws, "Network.setUserAgentOverride", {"userAgent": _FP_UA or CHROME_UA})
                print("UA re-asserted (same as session start)")
                print_beh(ws, "pre-submit")
                w32.pause("short")
                install_sig_hook()   # a reload may have replaced window.fetch
                import json as _json
                try:
                    cands = _json.loads(buttons)
                except Exception:
                    cands = []
                BAD = ("english", "portugu", "espa", "language", "privacy",
                       "terms", "cookie", "currency", "sign in", "log in")
                target = None
                for c in cands:                       # 1) testid / aria first
                    hay = ((c.get("d") or "") + " " + (c.get("a") or "")).lower()
                    if any(k in hay for k in ("continue", "submit", "signup", "sign-up")):
                        target = c
                        break
                if not target:                        # 2) visible text, no chrome
                    for c in reversed(cands):
                        t = (c.get("t") or "").lower()
                        if any(bad in t for bad in BAD):
                            continue
                        if any(k in t for k in ("continue", "sign up", "signup", "create")):
                            target = c
                            break
                # 3) otherwise fall through to the text-based os_click_btn below
                if target:
                    try:
                        w32._submit_next = True
                    except Exception:
                        pass
                    w32.click_at(target["x"], target["y"])
                    ok2 = True
                    print(f"  final button picked: {target.get('t')!r} at ({target['x']},{target['y']})")
                else:
                    ok2 = os_click_btn("\\bcontinue\\b", submit=True)
                if not ok2:
                    # After the password step the page can show a PASSKEY prompt
                    # instead of a Continue button: the visible buttons are then
                    # disabled placeholders plus one unlabelled enabled control.
                    # Dismiss the passkey offer, then click whatever remains.
                    for _w in range(12):
                        # locate the control, then click it with TRUSTED input:
                        # an untrusted element.click() is exactly what the
                        # anti-bot re-score rejects on this path
                        loc = ev(ws, """(() => {
                          const vis = b => { const r = b.getBoundingClientRect();
                                             return r.width > 0 && r.height > 0; };
                          const btns = Array.from(document.querySelectorAll('button,[role=button]'))
                                         .filter(b => !b.disabled && vis(b));
                          const lbl = b => ((b.innerText || '') + ' ' +
                                            (b.getAttribute('aria-label') || '')).trim();
                          const pick = btns.find(b => /passkey|not now|skip|later|use password/i.test(lbl(b)))
                                    || btns.find(b => /continue|sign ?up|next|create/i.test(lbl(b)));
                          if (!pick) return null;
                          const r = pick.getBoundingClientRect();
                          return JSON.stringify({x: Math.round(r.left + r.width / 2),
                                                 y: Math.round(r.top + r.height / 2),
                                                 t: (pick.innerText || '').trim().slice(0, 16)});
                        })()""")
                        if loc:
                            import json as _json
                            try:
                                _p = _json.loads(loc)
                                w32.click_at(int(_p["x"]), int(_p["y"]))
                                ok2 = "continue"
                            except Exception:
                                ok2 = "none"
                        else:
                            ok2 = "none"
                        if ok2 in ("skip", "continue"):
                            print(f"  [dbg] passkey/submit handled: {ok2}")
                            ok2 = True
                            break
                        # a passkey window may be blocking the submit: cancel it
                        if dismiss_passkey_popup("roblox"):
                            continue
                        if _w % 3 == 2 and dismiss_passkey_x11():
                            time.sleep(0.8)
                        time.sleep(0.6)
                    if ok2 is not True:
                        ok2 = False
                    if not ok2:
                        try:
                            _b = ev(ws, """JSON.stringify({
                              enabled: Array.from(document.querySelectorAll('button,[role=button]'))
                                .filter(b => !b.disabled)
                                .map(b => ((b.innerText||'').trim().slice(0,20) + '|' +
                                           (b.getAttribute('aria-label')||'').slice(0,20))),
                              iframes: Array.from(document.querySelectorAll('iframe')).map(f => ({
                                src: (f.src || '').slice(0,60),
                                w: Math.round(f.getBoundingClientRect().width),
                                h: Math.round(f.getBoundingClientRect().height),
                                reachable: (() => { try { return !!f.contentDocument; }
                                                    catch (e) { return false; } })()
                              })),
                              shadowHosts: Array.from(document.querySelectorAll('*'))
                                .filter(e => e.shadowRoot).map(e => e.tagName)
                            })""")
                            print("  [dbg] probe:", str(_b)[:700])
                        except Exception:
                            pass
                print(f"catch-up[{attempt}]: final Continue -> OS click: {ok2}")
                _t_click = time.time()
                rob, _ref = wait_cookie_checked(SUBMIT_WAIT, _t_click)
                if rob:
                    save_account(rob)
                    return 0
                if _ref == "silent_block":
                    print(f"submit swallowed (no signup request) at "
                          f"+{time.time() - _t_click:.0f}s -> recycling window")
                    return 1
                if _ref == "px_hold":
                    print(f"px hold challenge up at +{time.time() - _t_click:.0f}s"
                          " -> abandoning attempt (recycle this window)")
                    return 1
                if _ref:
                    print(f"refusal screen detected: {_ref} at "
                          f"+{time.time() - _t_click:.0f}s; ending attempt")
                    return 1
                if _hung():
                    print(f"no answer +{time.time() - _t_click:.0f}s after the click "
                          "(form up, submit button greyed out or spinning); ending attempt")
                    return 1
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
                    os_click_btn("\\bcontinue\\b", submit=True)
                    rob = wait_cookie(75, quiet=False)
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

