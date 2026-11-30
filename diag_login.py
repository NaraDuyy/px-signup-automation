"""Diagnose one login attempt: fills the form, submits, then reports what the
page says (URL, visible text, error elements). Never prints the password."""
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


def main():
    src = pathlib.Path(sys.argv[1])
    line = [l.strip() for l in src.read_text(encoding="utf-8").splitlines() if l.strip()][0]
    user, pwd, _ck = line.split(":", 2)
    proxy = [l.strip() for l in (HERE / "proxy.txt").read_text(encoding="utf-8").splitlines()
             if "country-BR-" in l][0]
    profile = TEMP / f"wv2_diag_{int(time.time())}"
    profile.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.update({"WV2_PROFILE": str(profile), "WV2_PORT": str(PORT),
                "WV2_PROXY": proxy, "WV2_START_URL": "https://www.roblox.com/login"})
    host = subprocess.Popen([PY, "-u", "webview2_host.py"], cwd=str(HERE), env=env,
                            stdout=open(HERE / "diag_host.log", "w"), stderr=subprocess.STDOUT,
                            creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
    try:
        print("connect:", connect())
        rpc("Network.enable"); rpc("Page.enable")
        rpc("Emulation.setUserAgentOverride", {"userAgent": UA})
        rpc("Page.navigate", {"url": "https://www.roblox.com/login"})
        for _ in range(90):
            if ev("!!(document.querySelector('#login-username')||document.querySelector('input[name=username]'))"):
                break
            time.sleep(1)
        print("form:", ev("location.href"))
        try:
            import win32_input as w32
            found = w32.find_host_window(f"Roblox Signup (WebView2 host) :{PORT}")
        except Exception as e:
            found = f"err {type(e).__name__}"
        print("win32 window found:", found)
        ev("""(() => {
          const u=document.querySelector('#login-username')||document.querySelector('input[name=username]');
          const p=document.querySelector('#login-password')||document.querySelector('input[name=password]');
          u.value=%s; u.dispatchEvent(new Event('input',{bubbles:true}));
          p.value=%s; p.dispatchEvent(new Event('input',{bubbles:true}));
          const b=document.querySelector('#login-button')||document.querySelector('button[type=submit]');
          b.click(); return 'submitted';
        })()""" % (json.dumps(user), json.dumps(pwd)))
        time.sleep(12)
        print("url:", ev("location.href"))
        print("text:", (ev("document.body.innerText") or "")[:400].replace("\n", " | "))
        print("errors:", ev("Array.from(document.querySelectorAll('[class*=error],[id*=error],[role=alert]')).map(e=>e.innerText).filter(Boolean).join(' / ')") or "none")
        print("captcha els:", ev("!!document.querySelector('#px-captcha, iframe[src*=arkose], #arkose-host, [id*=captcha]')"))
    finally:
        subprocess.run(["taskkill", "/F", "/T", "/PID", str(host.pid)], capture_output=True)
        print("host stopped")


if __name__ == "__main__":
    main()
