"""Full path: browser login -> game page -> click Play (page mints the launch
token) -> client starts -> UIA press-and-hold on the join challenge.

Usage: python play_after_login.py <accounts_file> [count] [start]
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


def verdict(since):
    f = [x for x in LOGS.glob("*_Player_*.log") if "Installer" not in x.name]
    f.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    if not f:
        return None
    try:
        txt = f[0].read_text(encoding="utf-8", errors="replace")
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


def login_and_play(user, pwd, i):
    profile = TEMP / f"wv2_pp_{int(time.time())}_{i}"
    profile.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.update({"WV2_PROFILE": str(profile), "WV2_PORT": str(PORT),
                "WV2_START_URL": "https://www.roblox.com/login", "WV2_TOPMOST": "1"})
    host = subprocess.Popen([PY, "-u", "webview2_host.py"], cwd=str(HERE), env=env,
                            stdout=open(HERE / "pp_host.log", "a"), stderr=subprocess.STDOUT,
                            creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
    try:
        if not connect():
            return "no_cdp"
        rpc("Network.enable"); rpc("Page.enable"); rpc("Runtime.enable")
        rpc("Emulation.setUserAgentOverride", {"userAgent": UA})
        rpc("Page.navigate", {"url": "https://www.roblox.com/login"})
        got_form = False
        for attempt in range(3):
            for _ in range(60):
                if ev("!!document.querySelector('#login-username')"):
                    got_form = True
                    break
                time.sleep(1)
            if got_form:
                break
            print(f"    form not up after 60s (try {attempt+1}) -> reload", flush=True)
            rpc("Page.navigate", {"url": "https://www.roblox.com/login"})
            time.sleep(5)
        if not got_form:
            return "no_form_after_retries"
        r = ev("""(() => {const u=document.querySelector('#login-username'), p=document.querySelector('#login-password');
          if(!u||!p) return null;
          const ru=u.getBoundingClientRect(), rp=p.getBoundingClientRect();
          return {u:[ru.left+ru.width/2, ru.top+ru.height/2], p:[rp.left+rp.width/2, rp.top+rp.height/2]};})()""")
        if not r:
            return "no_form"
        click(*r["u"]); time.sleep(0.2)
        rpc("Input.insertText", {"text": user}); time.sleep(0.2)
        click(*r["p"]); time.sleep(0.2)
        rpc("Input.insertText", {"text": pwd}); time.sleep(0.3)
        btn = ev("""(() => {const c=[...document.querySelectorAll('button,[role=button],input[type=submit]')];
          const b=c.find(e=>/^\\s*(log in|sign in|login)\\s*$/i.test((e.innerText||e.value||'').trim()));
          if(!b) return null; const r=b.getBoundingClientRect(); return {x:r.left+r.width/2,y:r.top+r.height/2};})()""")
        if not btn:
            return "no_button"
        click(btn["x"], btn["y"])

        # wait for a real session (up to 4 min: PoW ~60s + challenge)
        ok = False
        end = time.time() + 240
        holds = 0
        while time.time() < end:
            time.sleep(3)
            href = ev("location.href") or ""
            if "/home" in href or "roblox.com/home" in href:
                ok = True
                break
            if "hold the button" in (ev("document.body.innerText") or "").lower():
                holds += 1
                hh = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
                                     "-File", str(HERE / "uia_hold_host.ps1"),
                                     "-Title", f"Roblox Signup (WebView2 host) :{PORT}",
                                     "-HostPid", str(host.pid)],
                                    capture_output=True, text=True, timeout=90)
                print("    hold:", (hh.stdout or "").strip()[:60], flush=True)
                if holds >= 3:
                    break
                continue
        if not ok:
            return "login_incomplete:" + (ev("location.pathname") or "?")
        print("    logged in -> game page", flush=True)
        rpc("Page.navigate", {"url": f"https://www.roblox.com/games/{PLACE}/"})
        for _ in range(45):
            time.sleep(2)
            b = ev("""(() => {const c=[...document.querySelectorAll('button,[role=button],a')];
              const x=c.find(e=>/^\\s*(play|join)\\s*$/i.test((e.innerText||'').trim()));
              if(!x) return null; const r=x.getBoundingClientRect();
              return {x:r.left+r.width/2,y:r.top+r.height/2,dis:x.disabled};})()""")
            if b and not b.get("dis"):
                since = time.strftime("%Y-%m-%dT%H:%M:%S", time.gmtime())
                click(b["x"], b["y"])
                for _ in range(40):
                    time.sleep(1)
                    if client_running():
                        time.sleep(12)
                        subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
                                        "-File", str(HERE / "uia_hold_human.ps1")],
                                       capture_output=True, text=True, timeout=90)
                        for _ in range(25):
                            time.sleep(2)
                            v = verdict(since)
                            if v == "joined":
                                return "joined"
                        return verdict(since) or "no_verdict"
                return "play_clicked_no_client"
        return "no_play_button"
    finally:
        subprocess.run(["taskkill", "/F", "/T", "/PID", str(host.pid)], capture_output=True)
        subprocess.run(["taskkill", "/F", "/IM", "msedgewebview2.exe"], capture_output=True)
        time.sleep(2)


def main():
    src = pathlib.Path(sys.argv[1])
    count = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    start = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    rows = [l.strip() for l in src.read_text(encoding="utf-8").splitlines() if l.strip()]
    for i, line in enumerate(rows[start:start + count], start):
        user, pwd, _ = line.split(":", 2)
        subprocess.run(["powershell", "-NoProfile", "-Command",
                        "Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force"],
                       capture_output=True)
        t0 = time.time()
        res = login_and_play(user, pwd, i)
        print(f"{user[:16]:17s} {res:22s} {int(time.time()-t0)}s", flush=True)


if __name__ == "__main__":
    main()
