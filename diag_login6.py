"""Full login attempt: insertText both fields, verify, click Log In, report the
login POST and any PX press-and-hold, then hold it via UIA if present."""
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
TEMP = pathlib.Path(os.environ.get("TEMP", r"C:\Windows\Temp"))
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36")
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
    time.sleep(0.07)
    rpc("Input.dispatchMouseEvent", {"type": "mouseReleased", "x": x, "y": y, "button": "left", "clickCount": 1})


def main():
    src = pathlib.Path(sys.argv[1])
    line = [l.strip() for l in src.read_text(encoding="utf-8").splitlines() if l.strip()][0]
    user, pwd, _ = line.split(":", 2)
    proxy = [l.strip() for l in (HERE / "proxy.txt").read_text(encoding="utf-8").splitlines()
             if "country-BR-" in l][0]
    profile = TEMP / f"wv2_login6_{int(time.time())}"
    profile.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.update({"WV2_PROFILE": str(profile), "WV2_PORT": str(PORT),
                "WV2_PROXY": proxy, "WV2_START_URL": "https://www.roblox.com/login"})
    host = subprocess.Popen([PY, "-u", "webview2_host.py"], cwd=str(HERE), env=env,
                            stdout=open(HERE / "login6_host.log", "w"), stderr=subprocess.STDOUT,
                            creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
    try:
        print("connect:", connect())
        rpc("Network.enable")
        rpc("Page.enable")
        rpc("Emulation.setUserAgentOverride", {"userAgent": UA})
        rpc("Page.navigate", {"url": "https://www.roblox.com/login"})
        for _ in range(90):
            if ev("!!document.querySelector('#login-username')"):
                break
            time.sleep(1)
        r = ev("""(() => {const u=document.querySelector('#login-username'), p=document.querySelector('#login-password');
          const ru=u.getBoundingClientRect(), rp=p.getBoundingClientRect();
          return {u:[ru.left+ru.width/2, ru.top+ru.height/2], p:[rp.left+rp.width/2, rp.top+rp.height/2]};})()""")
        click(*r["u"]); time.sleep(0.25)
        rpc("Input.insertText", {"text": user}); time.sleep(0.25)
        click(*r["p"]); time.sleep(0.25)
        rpc("Input.insertText", {"text": pwd}); time.sleep(0.3)
        u_len = ev("((document.querySelector('#login-username')||{}).value||'').length")
        p_len = ev("((document.querySelector('#login-password')||{}).value||'').length")
        print(f"filled: user_len={u_len} pass_len={p_len} active={ev('document.activeElement.id')}")
        btn = ev("""(() => {const c=[...document.querySelectorAll('button,[role=button],input[type=submit]')];
          const b=c.find(e=>/^\\s*(log in|sign in|login)\\s*$/i.test((e.innerText||e.value||'').trim()));
          if(!b) return null; const r=b.getBoundingClientRect(); return {x:r.left+r.width/2,y:r.top+r.height/2,t:(b.innerText||'').trim()};})()""")
        print("button:", btn)
        if btn:
            click(btn["x"], btn["y"])
        for i in range(8):
            time.sleep(2)
            href = ev("location.href")
            txt = (ev("document.body.innerText") or "").lower()
            hold = ("hold the button" in txt or "confirm you" in txt or "verifying" in txt
                    or bool(ev("!!document.querySelector('#px-captcha,iframe[title*=human],iframe[title*=Verification]')")))
            posted = ev("performance.getEntriesByType('resource').some(e=>/v2\\/login|auth-token-service\\/v1\\/login/.test(e.name))")
            print(f"t+{(i+1)*2}s url={href} hold={hold} login_req={posted}")
            if hold or posted:
                break
        for i in range(10):
            time.sleep(3)
            href = ev("location.href")
            ck = None
            try:
                for c in rpc("Network.getAllCookies", {}).get("cookies", []):
                    if c.get("name") == ".ROBLOSECURITY" and c.get("value"):
                        ck = len(c["value"])
            except Exception:
                pass
            print(f"wait {(i+1)*3}s url={href} cookie_len={ck}")
            if ck or "home" in (href or ""):
                break
        print("tail text:", (ev("document.body.innerText") or "")[-300:].replace("\n", " | "))
        print("arkose/px:", ev("!!document.querySelector('iframe[src*=arkose],#px-captcha')"))
    finally:
        subprocess.run(["taskkill", "/F", "/T", "/PID", str(host.pid)], capture_output=True)
        print("host stopped")


if __name__ == "__main__":
    main()
