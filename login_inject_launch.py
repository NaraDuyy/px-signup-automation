"""Fresh browser login -> inject the cookie into the client's own store ->
launch the client as a process on the place URL -> report the join verdict.

No API ticket is used anywhere: the client authenticates from its cookie jar.

Usage: python login_inject_launch.py <accounts_file> [count] [start]
"""
import base64
import ctypes
import json
import os
import pathlib
import shutil
import subprocess
import sys
import time
from ctypes import wintypes

import requests
import websocket

HERE = pathlib.Path(r"C:/Users/ADMIN/Desktop/roblox-account-checker")
PY = sys.executable
PORT = 9231
PLACE = "920587237"
TEMP = pathlib.Path(os.environ.get("TEMP", r"C:\Windows\Temp"))
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36")
COOKIES = pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox/LocalStorage/RobloxCookies.dat"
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


class DATA_BLOB(ctypes.Structure):
    _fields_ = [("cbData", wintypes.DWORD), ("pbData", ctypes.POINTER(ctypes.c_char))]


crypt32 = ctypes.windll.crypt32
kernel32 = ctypes.windll.kernel32


def _blob(data):
    buf = ctypes.create_string_buffer(data, len(data))
    return DATA_BLOB(len(data), ctypes.cast(buf, ctypes.POINTER(ctypes.c_char)))


def unprotect(data):
    inb, outb = _blob(data), DATA_BLOB()
    if not crypt32.CryptUnprotectData(ctypes.byref(inb), None, None, None, None, 0, ctypes.byref(outb)):
        raise OSError("unprotect")
    out = ctypes.string_at(outb.pbData, outb.cbData)
    kernel32.LocalFree(outb.pbData)
    return out


def protect(data):
    inb, outb = _blob(data), DATA_BLOB()
    if not crypt32.CryptProtectData(ctypes.byref(inb), None, None, None, None, 0, ctypes.byref(outb)):
        raise OSError("protect")
    out = ctypes.string_at(outb.pbData, outb.cbData)
    kernel32.LocalFree(outb.pbData)
    return out


def inject(cookie):
    doc = json.loads(COOKIES.read_text(encoding="utf-8"))
    plain = unprotect(base64.b64decode(doc["CookiesData"])).decode("utf-8", "replace")
    shutil.copy2(COOKIES, str(COOKIES) + ".bak_inject4")
    lines = [l for l in plain.splitlines() if "\t.ROBLOSECURITY\t" not in l]
    lines.append(f"#HttpOnly_.roblox.com\tTRUE\t/\tFALSE\t0\t.ROBLOSECURITY\t{cookie}")
    doc["CookiesData"] = base64.b64encode(protect(("\n".join(lines) + "\n").encode())).decode()
    COOKIES.write_text(json.dumps(doc), encoding="utf-8")


def kill_client():
    subprocess.run(["powershell", "-NoProfile", "-Command",
                    "Get-Process RobloxPlayerBeta,RobloxPlayerInstaller -ErrorAction SilentlyContinue | Stop-Process -Force"],
                   capture_output=True)
    time.sleep(2)


def exe():
    roots = [pathlib.Path(r"C:/Program Files/Roblox/Versions"),
             pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "Versions"]
    c = []
    for r in roots:
        c += list(r.glob("version-*/RobloxPlayerBeta.exe"))
    c.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    return c[0]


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
    for k, v in (("game_join_loadtime", "joined"), ("challengeInvalidated", "captcha_rejected"),
                 ("challengedByGcs", "challenged")):
        if k in body:
            return v
    return None


def pick_proxy(i):
    try:
        brs = [l.strip() for l in (HERE / "proxy.txt").read_text(encoding="utf-8").splitlines()
               if "country-BR-" in l]
        if brs:
            return brs[i % len(brs)]
    except Exception:
        pass
    return ""


def browser_login(user, pwd, i):
    """Returns (cookie, host_process). Caller must close the host AFTER the
    client has picked the session up - closing first lets the cookie go stale."""
    profile = TEMP / f"wv2_li_{int(time.time())}_{i}"
    profile.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    env.update({"WV2_PROFILE": str(profile), "WV2_PORT": str(PORT),
                "WV2_START_URL": "https://www.roblox.com/login", "WV2_TOPMOST": "1"})
    px = pick_proxy(i)
    if px:
        env["WV2_PROXY"] = px
    host = subprocess.Popen([PY, "-u", "webview2_host.py"], cwd=str(HERE), env=env,
                            stdout=open(HERE / "li_host.log", "a"), stderr=subprocess.STDOUT,
                            creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
    try:
        if not connect():
            return None, host
        rpc("Network.enable"); rpc("Page.enable"); rpc("Runtime.enable")
        rpc("Emulation.setUserAgentOverride", {"userAgent": UA})
        rpc("Page.navigate", {"url": "https://www.roblox.com/login"})
        form = False
        for attempt in range(4):
            for _ in range(45):
                if ev("!!document.querySelector('#login-username')"):
                    form = True
                    break
                time.sleep(1)
            if form:
                break
            txt = (ev("document.body.innerText") or "").lower()
            if "hold the button" in txt or "verify you" in txt:
                print("    hold before form -> solving", flush=True)
                subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
                                "-File", str(HERE / "uia_hold_host.ps1"),
                                "-Title", f"Roblox Signup (WebView2 host) :{PORT}",
                                "-HostPid", str(host.pid)], capture_output=True, text=True, timeout=90)
                time.sleep(4)
                continue
            print(f"    no form (try {attempt+1}) -> reload", flush=True)
            rpc("Page.navigate", {"url": "https://www.roblox.com/login"})
            time.sleep(4)
        if not form:
            return None, host
        r = ev("""(() => {const u=document.querySelector('#login-username'), p=document.querySelector('#login-password');
          if(!u||!p) return null;
          const ru=u.getBoundingClientRect(), rp=p.getBoundingClientRect();
          return {u:[ru.left+ru.width/2, ru.top+ru.height/2], p:[rp.left+rp.width/2, rp.top+rp.height/2]};})()""")
        if not r:
            return None, host
        click(*r["u"]); time.sleep(0.2)
        rpc("Input.insertText", {"text": user}); time.sleep(0.2)
        click(*r["p"]); time.sleep(0.2)
        rpc("Input.insertText", {"text": pwd}); time.sleep(0.3)
        b = ev("""(() => {const c=[...document.querySelectorAll('button,[role=button],input[type=submit]')];
          const x=c.find(e=>/^\\s*(log in|sign in|login)\\s*$/i.test((e.innerText||e.value||'').trim()));
          if(!x) return null; const r=x.getBoundingClientRect(); return {x:r.left+r.width/2,y:r.top+r.height/2};})()""")
        if not b:
            return None, host
        click(b["x"], b["y"])
        holds = 0
        end = time.time() + 240
        while time.time() < end:
            time.sleep(3)
            if "hold the button" in (ev("document.body.innerText") or "").lower():
                holds += 1
                subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
                                "-File", str(HERE / "uia_hold_host.ps1"),
                                "-Title", f"Roblox Signup (WebView2 host) :{PORT}",
                                "-HostPid", str(host.pid)], capture_output=True, text=True, timeout=90)
                if holds >= 3:
                    break
                continue
            ck = None
            try:
                for c in rpc("Network.getAllCookies", {}).get("cookies", []):
                    if c.get("name") == ".ROBLOSECURITY" and c.get("value"):
                        ck = c["value"]
            except Exception:
                pass
            if ck:
                rq = requests.get("https://users.roblox.com/v1/users/authenticated",
                                  headers={"Cookie": ".ROBLOSECURITY=" + ck, "User-Agent": UA},
                                  timeout=20, proxies={"http": None, "https": None})
                if rq.status_code == 200:
                    return ck, host
        return None, host
    except Exception:
        return None, host


def main():
    src = pathlib.Path(sys.argv[1])
    count = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    start = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    rows = [l.strip() for l in src.read_text(encoding="utf-8").splitlines() if l.strip()]
    for i, line in enumerate(rows[start:start + count], start):
        user, pwd, _ = line.split(":", 2)
        print(f"=== {user[:14]} ===", flush=True)
        kill_client()
        ck, host = browser_login(user, pwd, i)
        if not ck:
            print("  login failed", flush=True)
            try:
                subprocess.run(["taskkill", "/F", "/T", "/PID", str(host.pid)], capture_output=True)
            except Exception:
                pass
            subprocess.run(["taskkill", "/F", "/IM", "msedgewebview2.exe"], capture_output=True)
            continue
        print("  logged in; injecting cookie", flush=True)
        try:
            inject(ck)
        except Exception as e:
            print("  inject failed:", type(e).__name__, str(e)[:80], flush=True)
            continue
        since = time.strftime("%Y-%m-%dT%H:%M:%S", time.gmtime())
        subprocess.Popen([str(exe()), f"roblox://experiences/start?placeId={PLACE}"])
        time.sleep(8)
        try:
            subprocess.run(["taskkill", "/F", "/T", "/PID", str(host.pid)], capture_output=True)
        except Exception:
            pass
        subprocess.run(["taskkill", "/F", "/IM", "msedgewebview2.exe"], capture_output=True)
        res = None
        for _ in range(20):
            time.sleep(2)
            res = verdict(since)
            if res:
                break
        print(f"  launch -> {res or 'no_verdict'}", flush=True)
        if res == "challenged":
            subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
                            "-File", str(HERE / "uia_hold_human.ps1")],
                           capture_output=True, text=True, timeout=90)
            for _ in range(20):
                time.sleep(2)
                v = verdict(since)
                if v == "joined":
                    print("  => joined", flush=True)
                    break


if __name__ == "__main__":
    main()
