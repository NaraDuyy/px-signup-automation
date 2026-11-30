"""Solve the press-and-hold gate in a real browser window with REAL OS input.

The ticket redeem returns an empty accountBlob for a flagged session; the client
turns that into a hard 403. The browser is where the gate can actually be
cleared, so this:

  1. starts a local credential-injecting proxy (one fresh exit per account),
  2. launches Edge on it, plants the account cookie and a per-account fingerprint,
  3. opens the game page and clicks Play,
  4. if the hold widget is present, presses and holds it with ctypes mouse_event
     (real hardware-level input, not CDP), for as long as the widget asks,
  5. reports whether the widget cleared and whether the anti-automation cookies
     (_px3 etc.) landed.

Usage:  python join_hold.py <account_index> [place_id]
"""
import json
import os
import pathlib
import subprocess
import sys
import time
from urllib.parse import quote

import requests
import websocket

HERE = pathlib.Path(__file__).resolve().parent
TEST = pathlib.Path(r"C:\Users\ADMIN\Desktop\Eldorado Uploader\eldorado"
                    r"\captcha_v2_accounts_2026_11_28.txt")
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
PORT = 9411
LPROXY = 8899

import ctypes
import ctypes.wintypes as wt

user32 = ctypes.windll.user32
user32.SetProcessDPIAware()


def cdp_alive(port):
    try:
        return requests.get("http://127.0.0.1:%d/json/version" % port, timeout=2).ok
    except Exception:
        return False


def start_authproxy(idx):
    lines = [l.strip() for l in (HERE / "proxy_live.txt").read_text(encoding="utf-8").splitlines() if l.strip()]
    p = lines[idx % len(lines)].split(":")
    subprocess.Popen([sys.executable, "authproxy.py", str(LPROXY),
                      "%s:%s" % (p[0], p[1]), "%s:%s" % (p[2], ":".join(p[3:]))],
                     cwd=str(HERE), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(2)
    r = subprocess.run(["curl", "-s", "-m", "20", "-x", "http://127.0.0.1:%d" % LPROXY,
                        "https://api.ipify.org"], capture_output=True, text=True)
    return (r.stdout or "").strip()[:20]


def hold_at(x, y, seconds):
    """Real OS press-and-hold at absolute screen coordinates."""
    user32.SetCursorPos(int(x), int(y))
    time.sleep(0.35)
    user32.mouse_event(0x0002, 0, 0, 0, 0)          # LEFTDOWN
    time.sleep(seconds)
    user32.mouse_event(0x0004, 0, 0, 0, 0)          # LEFTUP
    return True


def main():
    idx = int(sys.argv[1]) if len(sys.argv) > 1 else 0
    place = sys.argv[2] if len(sys.argv) > 2 else "920587237"
    acct = [l.strip() for l in TEST.read_text(encoding="utf-8").splitlines() if l.strip()][idx]
    user, pw, ck = acct.split(":", 2)
    print("account:", user, "| place:", place)

    exit_ip = start_authproxy(idx)
    print("exit:", exit_ip or "FAILED")

    prof = HERE / ("edge_hold_%d" % idx)
    proc = subprocess.Popen([EDGE, "--remote-debugging-port=%d" % PORT,
                             "--remote-allow-origins=*",
                             "--user-data-dir=%s" % prof,
                             "--proxy-server=http://127.0.0.1:%d" % LPROXY,
                             "--no-first-run", "--no-default-browser-check",
                             "--window-size=1280,900", "--window-position=0,0",
                             "about:blank"],
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    page = None
    for _ in range(45):
        time.sleep(1)
        if cdp_alive(PORT):
            tabs = requests.get("http://127.0.0.1:%d/json/list" % PORT, timeout=4).json()
            page = next((t for t in tabs if t.get("type") == "page"), None)
            if page:
                break
    if not page:
        raise SystemExit("no CDP")

    ws = websocket.create_connection(page["webSocketDebuggerUrl"], timeout=45)
    _id = 0

    def rpc(method, params=None, timeout=60):
        nonlocal _id
        _id += 1
        ws.send(json.dumps({"id": _id, "method": method, "params": params or {}}))
        ws.settimeout(timeout)
        while True:
            m = json.loads(ws.recv())
            if m.get("id") == _id:
                if "error" in m:
                    raise RuntimeError(m["error"].get("message"))
                return m.get("result", {})

    def ev(expr, timeout=45):
        r = rpc("Runtime.evaluate", {"expression": expr, "returnByValue": True,
                                     "awaitPromise": True}, timeout=timeout)
        return (r.get("result") or {}).get("value")

    # per-account fingerprint before any page loads
    try:
        import fingerprint as fpmod
        fp = fpmod.profile(1000 + idx)
        rpc("Network.setUserAgentOverride", {"userAgent": fp["ua"],
                                             "platform": fp["platform"],
                                             "acceptLanguage": fp["locale"] + ",en;q=0.9"})
        rpc("Page.addScriptToEvaluateOnNewDocument",
            {"source": fpmod.NOISE_JS.replace("__FP__", json.dumps(fp))})
    except Exception as e:
        print("fingerprint skipped:", type(e).__name__)

    rpc("Network.enable")
    rpc("Network.setCookie", {"name": ".ROBLOSECURITY", "value": ck,
                              "domain": ".roblox.com", "path": "/", "secure": True})
    rpc("Page.enable")
    rpc("Page.navigate", {"url": "https://www.roblox.com/games/%s/" % place})

    for _ in range(60):
        time.sleep(1)
        if ev("document.readyState") == "complete":
            break
    print("title:", (ev("document.title") or "")[:60])
    print("who:", ev("""(async () => { try { const r = await fetch('https://users.roblox.com/v1/users/authenticated',{credentials:'include'}); const j = await r.json(); return (j&&j.name)||('http '+r.status); } catch(e) { return 'err'; } })()"""))

    clicked = ev("""(() => { const b = document.querySelector('button[data-testid="play-button"], .game-play-btn, #game-details-play-button-container button');
                     if (!b) return 'no-button'; b.click(); return (b.innerText||'clicked').trim().slice(0,20); })()""")
    print("play:", clicked)

    state = None
    for t in range(30):
        time.sleep(1)
        state = ev("""(() => {
            const px = document.querySelector('#px-captcha');
            const ifr = [...document.querySelectorAll('iframe')].find(f => (f.src||'').includes('px') || (f.id||'').startsWith('px'));
            const txt = (document.body.innerText || '').toLowerCase();
            if (px || ifr) {
              const el = px || ifr;
              const r = el.getBoundingClientRect();
              return JSON.stringify({k:'hold', x: Math.round(r.left + r.width/2),
                                     y: Math.round(r.top + r.height/2),
                                     w: Math.round(r.width), h: Math.round(r.height),
                                     sx: window.screenX, sy: window.screenY,
                                     chrome_y: Math.round(window.outerHeight - window.innerHeight)});
            }
            if (/hold the button|verify you are (a )?human|press and hold/.test(txt))
              return JSON.stringify({k:'holdtext'});
            if (location.href.indexOf('roblox-player') === 0) return JSON.stringify({k:'launch'});
            return JSON.stringify({k:'wait'});
        })()""")
        if state and '"k":"hold"' in state:
            break
        if state and ('"k":"launch"' in state):
            break
    print("state:", state)

    if state and '"k":"hold"' in state:
        d = json.loads(state)
        # CSS pixel -> screen pixel: window origin + browser chrome + point
        sx = d["sx"] + d["x"]
        sy = d["sy"] + d["chrome_y"] + d["y"]
        print("holding at screen %d,%d for 8s" % (sx, sy))
        hold_at(sx, sy, 8.0)
        for t in range(20):
            time.sleep(1)
            after = ev("""(() => { const px = document.querySelector('#px-captcha');
                const vis = px && px.getBoundingClientRect().width > 40;
                return JSON.stringify({gone: !vis,
                  cookies: document.cookie.indexOf('_px3') >= 0}); })()""")
            if after and '"gone":true' in after:
                print("t+%ds: widget cleared, px cookies=%s" % (t + 1, '"cookies":true' in (after or "")))
                break
        else:
            print("widget still up after hold")

    ck_names = [c["name"] for c in rpc("Network.getCookies",
                                       {"urls": ["https://www.roblox.com/"]}).get("cookies", [])]
    print("px cookies present:", [n for n in ck_names if n.startswith("_px")])
    print("edge alive:", proc.poll() is None)


if __name__ == "__main__":
    main()
