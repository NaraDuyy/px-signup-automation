"""Local-login canary: real WebView2 login with user:pass through a BR exit,
capture the post-login .ROBLOSECURITY from CDP, no bonevn involved.

Usage:  python login_canary.py <count>
Reads the newest <count> accounts from created.txt that have no entry in
login_result.txt yet. Cookies/passwords are never printed.
"""
import json
import os
import pathlib
import re
import subprocess
import sys
import time

import requests
import websocket

HERE = pathlib.Path(__file__).resolve().parent
PY = sys.executable
PORT = 9231
TEMP = pathlib.Path(os.environ.get("TEMP", r"C:\Windows\Temp"))
CHROME_UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
             "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36")

_msg_id = 0
_WS = None


def rpc(method, params=None, timeout=45):
    global _msg_id, _WS
    _msg_id += 1
    _WS.settimeout(timeout)
    _WS.send(json.dumps({"id": _msg_id, "method": method, "params": params or {}}))
    while True:
        msg = json.loads(_WS.recv())
        if msg.get("id") == _msg_id:
            if "error" in msg:
                raise RuntimeError(msg["error"].get("message", str(msg["error"])))
            return msg.get("result", {})
        # ignore events


def ev(expr):
    r = rpc("Runtime.evaluate", {"expression": expr, "returnByValue": True,
                                 "awaitPromise": True})
    return r.get("result", {}).get("value")


def wait_for(expr, seconds, label):
    end = time.time() + seconds
    while time.time() < end:
        try:
            if ev(expr):
                return True
        except Exception:
            pass
        time.sleep(1)
    print(f"  timeout waiting for {label}")
    return False


def connect():
    global _WS
    for _ in range(180):
        try:
            targets = requests.get(f"http://127.0.0.1:{PORT}/json/list", timeout=3,
                                   proxies={"http": None, "https": None}).json()
            page = next(t for t in targets if t.get("type") == "page")
            _WS = websocket.create_connection(page["webSocketDebuggerUrl"], timeout=15)
            return True
        except Exception:
            time.sleep(1)
    return False


def get_cookie():
    r = rpc("Network.getAllCookies", {})
    for c in r.get("cookies", []):
        if c.get("name") == ".ROBLOSECURITY" and c.get("value"):
            return c["value"]
    return None


def pick_proxy():
    """BR exit from proxy.txt (proxy_config.url() can return any country)."""
    p = HERE / "proxy.txt"
    if p.exists():
        rows = [l.strip() for l in p.read_text(encoding="utf-8", errors="replace").splitlines() if l.strip()]
        br = [r for r in rows if re.search(r"country-BR-", r)]
        if br:
            return br[0]
        if rows:
            return rows[0]
    import proxy_config
    return proxy_config.url()


def login_one(user, pwd):
    rpc("Network.enable", {})
    rpc("Page.enable", {})
    rpc("Emulation.setUserAgentOverride", {"userAgent": CHROME_UA})
    rpc("Page.navigate", {"url": "https://www.roblox.com/login"})
    if not wait_for("!!(document.querySelector('#login-username')||document.querySelector('input[name=username]'))",
                    90, "login form"):
        return None, "no_form"

    # Real Win32 input: PX refuses synthetic JS events (same rule as the signup driver).
    try:
        import win32_input as w32
        if not w32.find_host_window(f"Roblox Signup (WebView2 host) :{PORT}"):
            print("  host window not found -- falling back to JS fill")
            w32 = None
    except Exception as e:
        print("  win32_input unavailable:", type(e).__name__)
        w32 = None

    rects = ev("""(() => {
      const g=s=>{const e=document.querySelector(s); if(!e) return null;
        const r=e.getBoundingClientRect();
        return {x:r.left+r.width/2, y:r.top+r.height/2};};
      return {u:g('#login-username')||g('input[name=username]'),
              p:g('#login-password')||g('input[name=password]'),
              b:g('#login-button')||g('button[type=submit]'),
              w:window.innerWidth, url:location.href};
    })()""")
    if not rects or not rects.get("u") or not rects.get("p"):
        return None, "no_rects"

    if w32:
        w32.set_scale(rects["w"])
        w32.focus()
        w32.click_at(rects["u"]["x"], rects["u"]["y"]); time.sleep(0.4)
        w32.type_text(user); time.sleep(0.3)
        w32.click_at(rects["p"]["x"], rects["p"]["y"]); time.sleep(0.4)
        w32.type_text(pwd); time.sleep(0.3)
        if rects.get("b"):
            w32.click_at(rects["b"]["x"], rects["b"]["y"])
        else:
            w32.press_key(w32.VK_RETURN)
    else:
        ev("""(() => {
          const u=document.querySelector('#login-username'), p=document.querySelector('#login-password');
          u.value=%s; u.dispatchEvent(new Event('input',{bubbles:true}));
          p.value=%s; p.dispatchEvent(new Event('input',{bubbles:true}));
          (document.querySelector('#login-button')||document.querySelector('button[type=submit]')).click();
        })()""" % (json.dumps(user), json.dumps(pwd)))
    time.sleep(4)

    if ev("!!document.querySelector('#px-captcha, iframe[src*=arkose], #arkose-host')"):
        return None, "challenge"

    end = time.time() + 120
    while time.time() < end:
        ck = get_cookie()
        if ck and "_|WARNING:" in ck:
            return ck, "ok"
        time.sleep(3)
    return None, "no_cookie:" + str(ev("location.pathname"))


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 5
    src = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else (HERE / "created.txt")
    done = set()
    lr = HERE / (f"login_result_{src.stem}.txt" if len(sys.argv) > 2 else "login_result.txt")
    if lr.exists():
        done = {l.split(":", 1)[0] for l in lr.read_text(encoding="utf-8", errors="replace").splitlines() if l.strip()}
    accts = []
    for line in (src if src.is_absolute() else HERE / src).read_text(encoding="utf-8", errors="replace").splitlines():
        p = line.split(":", 2)
        if len(p) == 3 and "_|WARNING:" in p[2] and p[0] not in done:
            accts.append(p)
    if not accts:
        print("no accounts available")
        return

    proxy = pick_proxy()
    reg = re.search(r"country-([A-Z]{2})-", proxy)
    print(f"login canary: {len(accts)} available, exit={reg.group(1) if reg else '??'}")

    ok = bad = 0
    for user, pwd, _old in accts[-n:]:
        print(f"\n=== {user[:12]} ===")
        profile = TEMP / f"wv2_login_{int(time.time())}_{user[:6]}"
        profile.mkdir(parents=True, exist_ok=True)
        env = {k: v for k, v in os.environ.items() if not k.upper().startswith("PX_")}
        env.update({"WV2_PROFILE": str(profile), "WV2_PORT": str(PORT),
                    "WV2_PROXY": proxy, "WV2_START_URL": "https://www.roblox.com/login"})
        host = subprocess.Popen([PY, "-u", "webview2_host.py"], cwd=str(HERE), env=env,
                                stdout=open(HERE / "login_host.log", "a"),
                                stderr=subprocess.STDOUT,
                                creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
        try:
            if not connect():
                print("  host did not expose CDP")
                bad += 1
                continue
            ck, stage = login_one(user, pwd)
            print("  result:", stage)
            if ck:
                with open(lr, "a", encoding="utf-8") as f:
                    f.write(f"{user}:{pwd}:{ck}\n")
                ok += 1
            else:
                bad += 1
        finally:
            try:
                subprocess.run(["taskkill", "/F", "/T", "/PID", str(host.pid)],
                               capture_output=True)
            except Exception:
                pass
            time.sleep(2)
    print(f"\nlogin canary done: ok={ok} fail={bad}")


if __name__ == "__main__":
    main()
