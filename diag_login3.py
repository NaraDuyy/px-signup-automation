"""Verify Win32 typing lands in the fields, then submit with Enter, and report
whether an actual login request was made."""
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
    user, pwd, _ = line.split(":", 2)
    proxy = [l.strip() for l in (HERE / "proxy.txt").read_text(encoding="utf-8").splitlines()
             if "country-BR-" in l][0]
    profile = TEMP / f"wv2_diag3_{int(time.time())}"
    profile.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.update({"WV2_PROFILE": str(profile), "WV2_PORT": str(PORT),
                "WV2_PROXY": proxy, "WV2_START_URL": "https://www.roblox.com/login"})
    host = subprocess.Popen([PY, "-u", "webview2_host.py"], cwd=str(HERE), env=env,
                            stdout=open(HERE / "diag_host3.log", "w"), stderr=subprocess.STDOUT,
                            creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
    try:
        print("connect:", connect())
        rpc("Network.enable"); rpc("Page.enable")
        rpc("Emulation.setUserAgentOverride", {"userAgent": UA})
        rpc("Page.navigate", {"url": "https://www.roblox.com/login"})
        for _ in range(90):
            if ev("!!document.querySelector('#login-username')"):
                break
            time.sleep(1)
        rects = ev("""(() => {
          const g=s=>{const e=document.querySelector(s); if(!e)return null;
            const r=e.getBoundingClientRect(); return {x:r.left+r.width/2,y:r.top+r.height/2};};
          return {u:g('#login-username'),p:g('#login-password'),w:window.innerWidth,
                  rect:(()=>{const r=document.querySelector('#login-username').getBoundingClientRect();
                             return [r.left,r.top,r.width,r.height];})()};})()""")
        print("field rect:", rects["rect"], "css_width:", rects["w"])

        import win32_input as w32
        hwnd = w32.find_host_window(f"Roblox Signup (WebView2 host) :{PORT}")
        print("hwnd:", hwnd)
        w32.set_scale(rects["w"]); w32.focus(); time.sleep(0.6)
        w32.click_at(rects["u"]["x"], rects["u"]["y"]); time.sleep(0.5)
        w32.type_text(user); time.sleep(0.6)
        got_u = ev("(document.querySelector('#login-username')||{}).value || ''")
        print("username field now:", repr(got_u)[:40])

        w32.click_at(rects["p"]["x"], rects["p"]["y"]); time.sleep(0.5)
        w32.type_text(pwd); time.sleep(0.6)
        got_p = ev("((document.querySelector('#login-password')||{}).value||'').length")
        print("password field length:", got_p)

        print("submitting with Enter")
        w32.press_key(w32.VK_RETURN)
        for i in range(8):
            time.sleep(4)
            href = ev("location.href")
            login_reqs = ev("performance.getEntriesByType('resource').map(e=>e.name).filter(n=>/v2\\/login|v1\\/login|authentication/.test(n))")
            print(f"t+{(i+1)*4}s url={href} login_reqs={login_reqs}")
            if login_reqs:
                break
        print("text:", (ev("document.body.innerText") or "")[:220].replace("\n", " | "))
        print("cookies:", ev("document.cookie.length"))
    finally:
        subprocess.run(["taskkill", "/F", "/T", "/PID", str(host.pid)], capture_output=True)
        print("host stopped")


if __name__ == "__main__":
    main()
