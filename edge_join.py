"""Visible Edge test: plant PX + session cookies, open the game, click Play.

Everything to roblox.com exits through the scoped RobloxTun route (BR), so the
PX cookies (solved on that same exit) are IP-consistent.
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
PLACE = "920587237"
PORT = 9333
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
PROFILE = pathlib.Path(os.environ.get("TEMP", ".")) / "edge_join_demo"

sol = json.loads((HERE / "px_solution.json").read_text(encoding="utf-8"))
px = sol.get("cookies") or {}
acct = (HERE / "acct.txt").read_text(encoding="utf-8").strip().split(":", 2)
user, pwd, ck = acct
print("account:", user, "px cookies:", sorted(px))

proc = subprocess.Popen([EDGE, f"--remote-debugging-port={PORT}",
                         f"--user-data-dir={PROFILE}", "--no-first-run",
                         "--no-default-browser-check", "--new-window", "about:blank"])
for _ in range(30):
    time.sleep(1)
    try:
        tabs = requests.get(f"http://127.0.0.1:{PORT}/json/list", timeout=3).json()
        page = next(t for t in tabs if t.get("type") == "page")
        break
    except Exception:
        page = None
if not page:
    raise SystemExit("Edge did not expose CDP")

ws = websocket.create_connection(page["webSocketDebuggerUrl"], timeout=30)
i = 0


def rpc(method, params=None, timeout=40):
    global i
    i += 1
    ws.send(json.dumps({"id": i, "method": method, "params": params or {}}))
    ws.settimeout(timeout)
    while True:
        m = json.loads(ws.recv())
        if m.get("id") == i:
            if "error" in m:
                raise RuntimeError(m["error"].get("message"))
            return m.get("result", {})


def ev(expr):
    r = rpc("Runtime.evaluate", {"expression": expr, "returnByValue": True, "awaitPromise": True})
    return (r.get("result") or {}).get("value")


rpc("Network.enable")
for name, value in list(px.items()) + [[".ROBLOSECURITY", ck]]:
    rpc("Network.setCookie", {"name": name, "value": str(value), "domain": ".roblox.com",
                              "path": "/", "secure": True})
print("cookies planted:", sorted(list(px) + [".ROBLOSECURITY"]))
rpc("Page.enable")
url = f"https://www.roblox.com/games/{PLACE}/Adopt-Me"
rpc("Page.navigate", {"url": url})
print("navigated:", url)

for _ in range(45):
    time.sleep(1)
    if ev("document.readyState") == "complete" and ev(
            "!!document.querySelector('button[data-testid=\"play-button\"], .game-play-btn, #game-details-play-button-container button')"):
        break
print("title:", ev("document.title"))
print("logged in name:", ev("""(async () => { try { const r = await fetch('https://users.roblox.com/v1/users/authenticated', {credentials:'include'}); const j = await r.json(); return (j && j.name) || ('http ' + r.status); } catch(e) { return 'err'; } })()"""))

clicked = ev("""(() => { const b = document.querySelector('button[data-testid="play-button"], .game-play-btn, #game-details-play-button-container button'); if (!b) return 'no-button'; b.click(); return b.innerText.trim() || 'clicked'; })()""")
print("play:", clicked)

for t in range(25):
    time.sleep(1)
    state = ev("""(() => {
        const ifr = [...document.querySelectorAll('iframe')].find(f => (f.src||'').includes('arkoselabs') || (f.id||'').startsWith('arkose') || (f.src||'').includes('px-cloud'));
        if (ifr) return 'CAPTCHA_FRAME ' + (ifr.src||'').slice(0, 90);
        const txt = (document.body.innerText||'');
        if (txt.includes('Hold the button') || txt.includes('verify you are a human')) return 'CAPTCHA_TEXT';
        if (location.href.startsWith('roblox-player')) return 'LAUNCH ' + location.href.slice(0, 40);
        if (txt.includes('Launching')) return 'LAUNCHING';
        return 'waiting';
    })()""")
    if state != "waiting":
        print(f"t+{t}s:", state)
        break
else:
    print("no captcha / no launch within 25s; body:", (ev("document.body.innerText.slice(0,160)") or "").replace("\n", " "))
print("edge alive:", proc.poll() is None)
