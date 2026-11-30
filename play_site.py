"""Launch the game the way a human does: plant the session cookie in a browser
profile, open the game page, click Play, and let the page mint the launch token
and hand it to the client. Then handle the join challenge.

Usage: python play_site.py <accounts_file> [count] [start]
"""
import json
import os
import pathlib
import subprocess
import sys
import time

import requests
import websocket

HERE = pathlib.Path(r"C:/Users/ADMIN/Desktop/roblox-account-checker")
PY = sys.executable
PORT = 9231
PLACE = "920587237"
TEMP = pathlib.Path(os.environ.get("TEMP", r"C:\Windows\Temp"))
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36")
LOGS = pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "logs"
_msg = 0
WS = None


def rpc(method, params=None, timeout=45):
    global _msg, WS
    _msg += 1
    WS.settimeout(timeout)
    WS.send(json.dumps({"id": _msg, "method": method, "params": params or {}}))
    while True:
        m = json.loads(WS.recv())
        if m.get("id") == _msg:
            if "error" in m:
                raise RuntimeError(m["error"].get("message", str(m["error"])))
            return m.get("result", {})


def ev(expr):
    r = rpc("Runtime.evaluate", {"expression": expr, "returnByValue": True, "awaitPromise": True})
    return r.get("result", {}).get("value")


def connect():
    global WS
    for _ in range(120):
        try:
            t = requests.get(f"http://127.0.0.1:{PORT}/json/list", timeout=3,
                             proxies={"http": None, "https": None}).json()
            page = next(x for x in t if x.get("type") == "page")
            WS = websocket.create_connection(page["webSocketDebuggerUrl"], timeout=15)
            return True
        except Exception:
            time.sleep(1)
    return False


def click(x, y):
    rpc("Input.dispatchMouseEvent", {"type": "mouseMoved", "x": x, "y": y})
    rpc("Input.dispatchMouseEvent", {"type": "mousePressed", "x": x, "y": y, "button": "left", "clickCount": 1})
    time.sleep(0.08)
    rpc("Input.dispatchMouseEvent", {"type": "mouseReleased", "x": x, "y": y, "button": "left", "clickCount": 1})


def client_running():
    r = subprocess.run(["powershell", "-NoProfile", "-Command",
                        "@(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count"],
                       capture_output=True, text=True)
    try:
        return int((r.stdout or "0").strip().splitlines()[-1]) > 0
    except Exception:
        return False


def kill_all():
    subprocess.run(["powershell", "-NoProfile", "-Command",
                    "Get-Process RobloxPlayerBeta,RobloxPlayerInstaller -ErrorAction SilentlyContinue | Stop-Process -Force"],
                   capture_output=True)
    subprocess.run(["taskkill", "/F", "/T", "/PID", "0"], capture_output=True)


def newest_log():
    f = [x for x in LOGS.glob("*_Player_*.log") if "Installer" not in x.name]
    f.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    return f[0] if f else None


def verdict(since):
    log = newest_log()
    if not log:
        return None
    try:
        txt = log.read_text(encoding="utf-8", errors="replace")
    except Exception:
        return None
    body = "\n".join(l for l in txt.splitlines() if l[:19] >= since[:19])
    if "game_join_loadtime" in body:
        return "joined"
    if "challengeInvalidated" in body:
        return "captcha_rejected"
    if "challengedByGcs" in body:
        return "challenged"
    return None


def main():
    src = pathlib.Path(sys.argv[1])
    count = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    start = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    rows = [l.strip() for l in src.read_text(encoding="utf-8").splitlines() if l.strip()]
    rows = rows[start:start + count]
    for i, line in enumerate(rows):
        user, pwd, ck = line.split(":", 2)
        print(f"=== {user[:14]} ===", flush=True)
        kill_all()
        profile = TEMP / f"wv2_play_{int(time.time())}_{i}"
        profile.mkdir(parents=True, exist_ok=True)
        env = dict(os.environ)
        env.update({"WV2_PROFILE": str(profile), "WV2_PORT": str(PORT),
                    "WV2_START_URL": f"https://www.roblox.com/games/{PLACE}/",
                    "WV2_TOPMOST": "1"})
        host = subprocess.Popen([PY, "-u", "webview2_host.py"], cwd=str(HERE), env=env,
                                stdout=open(HERE / "play_host.log", "a"), stderr=subprocess.STDOUT,
                                creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
        try:
            if not connect():
                print("  no cdp", flush=True)
                continue
            rpc("Network.enable"); rpc("Page.enable"); rpc("Runtime.enable")
            rpc("Emulation.setUserAgentOverride", {"userAgent": UA})
            rpc("Network.setCookie", {"name": ".ROBLOSECURITY", "value": ck,
                                      "domain": ".roblox.com", "path": "/",
                                      "secure": True, "httpOnly": True})
            rpc("Page.navigate", {"url": f"https://www.roblox.com/games/{PLACE}/"})
            logged = None
            for _ in range(90):
                time.sleep(1)
                logged = ev("!!document.querySelector('#nav-avatar, .avatar-card-container, [data-testid=navbar-avatar], .user-avatar-header, #header-user-menu, [id*=nav-user], .navbar-right')")
                if logged:
                    break
            print("  page loaded, logged-in markers:", logged, flush=True)
            btn = None
            for _ in range(45):
                btn = ev("""(() => {
                  const c=[...document.querySelectorAll('button,[role=button],a')];
                  const b=c.find(e=>/^\\s*(play|join)\\s*$/i.test((e.innerText||'').trim()));
                  if(!b) return null; const r=b.getBoundingClientRect();
                  return {x:r.left+r.width/2,y:r.top+r.height/2,t:(b.innerText||'').trim(),dis:b.disabled};})()""")
                if btn and not btn.get("dis"):
                    break
                time.sleep(2)
            print("  play button:", btn, flush=True)
            if not btn:
                print("  no play button (challenge or logged out?)", flush=True)
                print("  text:", (ev("document.body.innerText") or "")[:160].replace(chr(10), " | "), flush=True)
                continue
            since = time.strftime("%Y-%m-%dT%H:%M:%S", time.gmtime())
            click(btn["x"], btn["y"])
            started = False
            for _ in range(40):
                time.sleep(1)
                if client_running():
                    started = True
                    break
            print("  client started:", started, flush=True)
            if not started:
                print("  text:", (ev("document.body.innerText") or "")[:160].replace(chr(10), " | "), flush=True)
                continue
            # join challenge handling
            time.sleep(12)
            subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
                            "-File", str(HERE / "uia_hold_human.ps1")],
                           capture_output=True, text=True, timeout=90)
            res = None
            for _ in range(25):
                time.sleep(2)
                res = verdict(since)
                if res == "joined":
                    break
            print(f"  => {res or 'no_verdict'}", flush=True)
        finally:
            subprocess.run(["taskkill", "/F", "/T", "/PID", str(host.pid)], capture_output=True)
            subprocess.run(["taskkill", "/F", "/IM", "msedgewebview2.exe"], capture_output=True)
            time.sleep(2)


if __name__ == "__main__":
    main()
