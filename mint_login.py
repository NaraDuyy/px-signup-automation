"""Login with a pre-minted PX session: mint _px3/_pxvid/pxcts for the login page
through a BR exit, plant them in the browser profile, then submit the login.

Usage: python mint_login.py <accounts_file> [count] [start]
"""
import json
import os
import pathlib
import subprocess
import sys
import time

import requests
import websocket

import px_solver

HERE = pathlib.Path(r"C:/Users/ADMIN/Desktop/roblox-account-checker")
PY = sys.executable
PORT = 9231
TEMP = pathlib.Path(os.environ.get("TEMP", r"C:\Windows\Temp"))
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36")
_msg = 0
WS = None
EVENTS = []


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
        EVENTS.append(m)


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


def plant(cookies):
    n = 0
    for name, value in (cookies or {}).items():
        try:
            rpc("Network.setCookie", {"name": name, "value": value, "domain": ".roblox.com",
                                      "path": "/", "secure": True})
            n += 1
        except Exception:
            pass
    return n


def main():
    src = pathlib.Path(sys.argv[1])
    count = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    start = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    rows = [l.strip() for l in src.read_text(encoding="utf-8").splitlines() if l.strip()]
    rows = rows[start:start + count]
    brs = [l.strip() for l in (HERE / "proxy.txt").read_text(encoding="utf-8").splitlines()
           if "country-BR-" in l]
    for i, line in enumerate(rows):
        user, pwd, _ = line.split(":", 2)
        proxy = brs[i % len(brs)]
        print(f"=== {user[:14]} ===", flush=True)
        try:
            sol = px_solver.solve_px("solvehub,halva", url="https://www.roblox.com/login",
                                     proxy=proxy, country="BR", timeout=240)
        except Exception as e:
            print("  mint failed:", type(e).__name__, str(e)[:90], flush=True)
            continue
        profile = TEMP / f"wv2_mint_{int(time.time())}_{i}"
        profile.mkdir(parents=True, exist_ok=True)
        env = dict(os.environ)
        env.update({"WV2_PROFILE": str(profile), "WV2_PORT": str(PORT), "WV2_PROXY": proxy,
                    "WV2_START_URL": "https://www.roblox.com/login", "WV2_TOPMOST": "1"})
        host = subprocess.Popen([PY, "-u", "webview2_host.py"], cwd=str(HERE), env=env,
                                stdout=open(HERE / "mint_host.log", "a"), stderr=subprocess.STDOUT,
                                creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
        try:
            if not connect():
                print("  no cdp", flush=True)
                continue
            rpc("Network.enable"); rpc("Page.enable"); rpc("Runtime.enable")
            rpc("Emulation.setUserAgentOverride", {"userAgent": sol.get("user_agent") or UA})
            planted = plant(sol.get("cookies"))
            print(f"  planted {planted} px cookies", flush=True)
            rpc("Page.navigate", {"url": "https://www.roblox.com/login"})
            for _ in range(120):
                if ev("!!document.querySelector('#login-username')"):
                    break
                time.sleep(1)
            r = ev("""(() => {const u=document.querySelector('#login-username'), p=document.querySelector('#login-password');
              if(!u||!p) return null;
              const ru=u.getBoundingClientRect(), rp=p.getBoundingClientRect();
              return {u:[ru.left+ru.width/2, ru.top+ru.height/2], p:[rp.left+rp.width/2, rp.top+rp.height/2]};})()""")
            if not r:
                print("  no form", flush=True)
                continue
            click(*r["u"]); time.sleep(0.2)
            rpc("Input.insertText", {"text": user}); time.sleep(0.2)
            click(*r["p"]); time.sleep(0.2)
            rpc("Input.insertText", {"text": pwd}); time.sleep(0.3)
            btn = ev("""(() => {const c=[...document.querySelectorAll('button,[role=button],input[type=submit]')];
              const b=c.find(e=>/^\\s*(log in|sign in|login)\\s*$/i.test((e.innerText||e.value||'').trim()));
              if(!b) return null; const r=b.getBoundingClientRect(); return {x:r.left+r.width/2,y:r.top+r.height/2};})()""")
            if btn:
                click(btn["x"], btn["y"])
            hold = False
            end = time.time() + 60
            while time.time() < end:
                time.sleep(2)
                if "hold the button" in (ev("document.body.innerText") or "").lower():
                    hold = True
                    break
                if "home" in (ev("location.href") or ""):
                    break
            # drain events and report the login POST verdict
            try:
                WS.settimeout(2)
                for _ in range(3):
                    EVENTS.append(json.loads(WS.recv()))
            except Exception:
                pass
            for e in EVENTS:
                if e.get("method") == "Network.responseReceived":
                    u = e["params"]["response"]["url"]
                    if "v2/login" in u or "auth-token-service/v1/login" in u:
                        hdr = {k.lower(): v for k, v in e["params"]["response"].get("headers", {}).items()}
                        ch = {k: v for k, v in hdr.items() if k.startswith("rblx") or "challenge" in k}
                        print("  login resp:", e["params"]["response"]["status"], u[:60], flush=True)
                        if ch:
                            print("    challenge-type:", ch.get("rblx-challenge-type"),
                                  "| id:", str(ch.get("rblx-challenge-id"))[:40], flush=True)
                            md = ch.get("rblx-challenge-metadata")
                            if md:
                                import base64
                                try:
                                    print("    metadata(full):", base64.b64decode(md)[:900], flush=True)
                                except Exception:
                                    print("    metadata(raw):", str(md)[:120], flush=True)
            # post-403 trace: what does the page call after the challenge?
            try:
                WS.settimeout(1)
                t_end = time.time() + 15
                while time.time() < t_end:
                    try:
                        EVENTS.append(json.loads(WS.recv()))
                    except Exception:
                        pass
            except Exception:
                pass
            seen = []
            for e in EVENTS:
                if e.get("method") == "Network.requestWillBeSent":
                    u = e["params"]["request"]["url"]
                    if u not in seen:
                        seen.append(u)
            print("post-403 requests:", flush=True)
            for u in seen[-14:]:
                print("   ", u[:110], flush=True)
            href = ev("location.href")
            errs = ev("Array.from(document.querySelectorAll('[class*=error],[id*=error],[role=alert]')).map(e=>e.innerText).filter(Boolean).join(' / ')")
            print(f"  hold={hold} url={href}", flush=True)
            print("  errors:", (errs or "none")[:160], flush=True)
            print("  text tail:", (ev("document.body.innerText") or "")[-180:].replace(chr(10), " | "), flush=True)
        finally:
            subprocess.run(["taskkill", "/F", "/T", "/PID", str(host.pid)], capture_output=True)
            subprocess.run(["taskkill", "/F", "/IM", "msedgewebview2.exe"], capture_output=True)
            time.sleep(2)


if __name__ == "__main__":
    main()
