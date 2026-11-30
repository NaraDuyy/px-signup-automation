"""End-to-end join attempt with ONE exit for browser AND client.

Why: the client ignores --proxy-server, and its WebLogin 403s in ~2 s. If that
is IP/PX-state binding, then the browser (which mints the launch ticket) and the
client (which redeems it) must leave through the same exit. This does the whole
chain in one process so nothing races over port 8899.

    python join_full.py <account_index> [place]
"""
import json
import os
import pathlib
import re
import subprocess
import sys
import time
import ctypes
from urllib.parse import quote

import requests
import websocket

HERE = pathlib.Path(__file__).resolve().parent
TEST = pathlib.Path(r"C:\Users\ADMIN\Desktop\Eldorado Uploader\eldorado"
                    r"\captcha_v2_accounts_2026_11_28.txt")
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
PORT = 9422
LPROXY = 8899
REG = r"HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings"
user32 = ctypes.windll.user32
user32.SetProcessDPIAware()


def sh(cmd):
    return subprocess.run(cmd, capture_output=True, text=True, shell=False)


def kill_all():
    for name in ("msedge.exe", "RobloxPlayerBeta.exe"):
        out = sh(["tasklist", "/FO", "CSV", "/NH"]).stdout
        for line in out.splitlines():
            if line.lower().startswith(name.lower()):
                pid = line.split(",")[1].strip('"')
                sh(["taskkill", "/F", "/PID", pid])
    sh(["taskkill", "/F", "/IM", "authproxy.exe"])
    # python authproxy processes
    out = sh(["powershell", "-NoProfile", "-Command",
              "Get-CimInstance Win32_Process -Filter \"Name='python.exe'\" | "
              "Where-Object { $_.CommandLine -match 'authproxy' } | "
              "ForEach-Object { $_.ProcessId }"]).stdout
    for pid in out.split():
        sh(["taskkill", "/F", "/PID", pid])
    time.sleep(2)


def sys_proxy(on):
    if on:
        sh(["reg", "add", REG, "/v", "ProxyEnable", "/t", "REG_DWORD", "/d", "1", "/f"])
        sh(["reg", "add", REG, "/v", "ProxyServer", "/t", "REG_SZ",
            "/d", "127.0.0.1:%d" % LPROXY, "/f"])
        sh(["netsh", "winhttp", "set", "proxy", "127.0.0.1:%d" % LPROXY])
    else:
        sh(["reg", "add", REG, "/v", "ProxyEnable", "/t", "REG_DWORD", "/d", "0", "/f"])
        sh(["netsh", "winhttp", "reset", "proxy"])


def main():
    idx = int(sys.argv[1]) if len(sys.argv) > 1 else 0
    place = sys.argv[2] if len(sys.argv) > 2 else "920587237"
    acct = [l.strip() for l in TEST.read_text(encoding="utf-8").splitlines() if l.strip()][idx]
    user, pw, ck = acct.split(":", 2)
    print("account:", user)

    kill_all()
    lines = [l.strip() for l in (HERE / "proxy_live.txt").read_text(encoding="utf-8").splitlines() if l.strip()]
    p = lines[idx % len(lines)].split(":")
    ap = subprocess.Popen([sys.executable, "authproxy.py", str(LPROXY),
                           "%s:%s" % (p[0], p[1]), "%s:%s" % (p[2], ":".join(p[3:]))],
                          cwd=str(HERE), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(3)
    ip = sh(["curl", "-s", "-m", "20", "-x", "http://127.0.0.1:%d" % LPROXY,
             "https://api.ipify.org"]).stdout.strip()
    print("exit:", ip or "FAILED")

    prof = HERE / ("edge_full_%d" % idx)
    edge_log = open(HERE / ("edge_full_%d.log" % idx), "w")
    edge = subprocess.Popen([EDGE, "--remote-debugging-port=%d" % PORT,
                             "--remote-allow-origins=*",
                             "--user-data-dir=%s" % prof,
                             "--proxy-server=http://127.0.0.1:%d" % LPROXY,
                             "--no-first-run", "--no-default-browser-check",
                             "--window-size=1280,900", "--window-position=0,0",
                             "about:blank"],
                            stdout=edge_log, stderr=subprocess.STDOUT)
    page = None
    for _ in range(45):
        time.sleep(1)
        try:
            tabs = requests.get("http://127.0.0.1:%d/json/list" % PORT, timeout=3).json()
            page = next((t for t in tabs if t.get("type") == "page"), None)
            if page:
                break
        except Exception:
            pass
    if not page:
        raise SystemExit("no CDP")

    ws = websocket.create_connection(page["webSocketDebuggerUrl"], timeout=45)
    st = {"id": 0}

    def rpc(method, params=None, timeout=60):
        st["id"] += 1
        ws.send(json.dumps({"id": st["id"], "method": method, "params": params or {}}))
        ws.settimeout(timeout)
        while True:
            m = json.loads(ws.recv())
            if m.get("id") == st["id"]:
                if "error" in m:
                    raise RuntimeError(m["error"].get("message"))
                return m.get("result", {})

    def ev(expr, timeout=45):
        r = rpc("Runtime.evaluate", {"expression": expr, "returnByValue": True,
                                     "awaitPromise": True}, timeout=timeout)
        return (r.get("result") or {}).get("value")

    try:
        import fingerprint as fpmod
        fp = fpmod.profile(2000 + idx)
        rpc("Network.setUserAgentOverride", {"userAgent": fp["ua"],
                                             "platform": fp["platform"],
                                             "acceptLanguage": fp["locale"] + ",en;q=0.9"})
        rpc("Page.addScriptToEvaluateOnNewDocument",
            {"source": fpmod.NOISE_JS.replace("__FP__", json.dumps(fp))})
    except Exception:
        pass

    rpc("Network.enable")
    rpc("Network.setCookie", {"name": ".ROBLOSECURITY", "value": ck,
                              "domain": ".roblox.com", "path": "/", "secure": True})
    rpc("Page.enable")
    rpc("Page.navigate", {"url": "https://www.roblox.com/games/%s/" % place})
    for _ in range(60):
        time.sleep(1)
        if ev("document.readyState") == "complete":
            break
    print("who:", ev("""(async () => { try { const r = await fetch('https://users.roblox.com/v1/users/authenticated',{credentials:'include'}); const j = await r.json(); return (j&&j.name)||('http '+r.status); } catch(e) { return 'err'; } })()"""))

    pos = ev("""(() => { const b = document.querySelector('[data-testid="play-button"]');
                  if (!b) return null; const r = b.getBoundingClientRect();
                  return JSON.stringify({x: Math.round(r.left+r.width/2), y: Math.round(r.top+r.height/2),
                                         sx: window.screenX, sy: window.screenY,
                                         cy: Math.round(window.outerHeight-window.innerHeight)}); })()""")
    if not pos:
        print("no play button")
        return
    d = json.loads(pos)
    sx, sy = d["sx"] + d["x"], d["sy"] + d["cy"] + d["y"]
    user32.SetCursorPos(sx, sy)
    time.sleep(0.4)
    user32.mouse_event(0x0002, 0, 0, 0, 0)
    time.sleep(0.1)
    user32.mouse_event(0x0004, 0, 0, 0, 0)
    print("clicked play at", sx, sy)

    uri = None
    for t in range(40):
        time.sleep(1)
        got = ev("JSON.stringify([...document.querySelectorAll('iframe')]"
                 ".map(f => f.src || '').filter(s => s.indexOf('roblox-player') === 0))")
        arr = json.loads(got or "[]")
        if arr:
            uri = arr[0]
            print("launch uri at t+%ds len=%d" % (t + 1, len(uri)))
            break
    if not uri:
        print("no launch uri -- body:",
              (ev("(document.body.innerText||'').slice(0,120)") or "").replace("\n", " "))
        return

    sys_proxy(True)
    logs = pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "logs"
    before = {p.name for p in logs.glob("*.log")}
    cands = []
    for root in (pathlib.Path(r"C:/Program Files/Roblox/Versions"),
                 pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "Versions"):
        cands += list(root.glob("version-*/RobloxPlayerBeta.exe"))
    cands.sort(key=lambda q: q.stat().st_mtime, reverse=True)
    proc = subprocess.Popen([str(cands[0]), uri], close_fds=True)
    print("client pid:", proc.pid, "| client exit via system proxy")
    newest, deadline = None, time.time() + 90
    while time.time() < deadline:
        time.sleep(3)
        fresh = [q for q in logs.glob("*.log") if q.name not in before]
        if fresh:
            newest = max(fresh, key=lambda q: q.stat().st_mtime)
            break
    print("new log:", newest.name if newest else "none")
    time.sleep(30)
    if newest:
        txt = newest.read_text(encoding="utf-8", errors="replace")
        keys = [l for l in txt.splitlines()
                if re.search(r"WebLogin|GameJoin|Joining|PlaceLauncher|statusCode:4|statusCode:5|Connected|disconnect", l)]
        for l in keys[-10:]:
            print("  ", l[:170])
    print("client alive:", proc.poll() is None)
    sys_proxy(False)


if __name__ == "__main__":
    main()
