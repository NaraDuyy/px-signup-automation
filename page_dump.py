"""What does /createaccount actually serve to the home connection?

Starts the same WebView2 host with no proxy, navigates one tab, and reports
title/url/visible text/input count plus a screenshot.
"""
import base64
import json
import os
import pathlib
import shutil
import subprocess
import sys
import time

import requests
from websocket import create_connection

HERE = pathlib.Path(__file__).resolve().parent
PY = sys.executable
PORT = "9334"
prof = HERE / "_dump_profile"
proxy = HERE / "proxy.txt"
bak = HERE / "proxy.txt.hold"

shutil.rmtree(prof, ignore_errors=True)
prof.mkdir(parents=True, exist_ok=True)
had = proxy.exists()
if had:
    if bak.exists():
        bak.unlink()
    proxy.rename(bak)

host = None
try:
    env = os.environ.copy()
    for k in ("WV2_PROXY", "STEALTH_PROXY"):
        env.pop(k, None)
    env.update({"WV2_PROFILE": str(prof), "WV2_PORT": PORT, "WV2_SEED": "dump1",
                "PX_NO_MINT": "1"})
    host = subprocess.Popen([PY, "-u", "webview2_host.py"], cwd=str(HERE), env=env,
                            stdout=open(HERE / "dump_host.log", "w"), stderr=subprocess.STDOUT)
    t0 = time.time()
    while time.time() - t0 < 40:
        try:
            if requests.get(f"http://127.0.0.1:{PORT}/json/list", timeout=2).status_code == 200:
                break
        except Exception:
            pass
        time.sleep(0.4)

    tabs = requests.get(f"http://127.0.0.1:{PORT}/json/list", timeout=5).json()
    page = next(t for t in tabs if t.get("type") == "page")
    ws = create_connection(page["webSocketDebuggerUrl"], timeout=40)
    n = [0]

    def cmd(method, **params):
        n[0] += 1
        ws.send(json.dumps({"id": n[0], "method": method, "params": params}))
        while True:
            msg = json.loads(ws.recv())
            if msg.get("id") == n[0]:
                return msg.get("result", {})

    cmd("Page.enable")
    cmd("Page.navigate", url="https://www.roblox.com/createaccount")
    for _ in range(3):
        time.sleep(10)
        probe = cmd("Runtime.evaluate", expression="""(() => ({
          t: document.title, u: location.href, rs: document.readyState,
          inputs: document.querySelectorAll('input').length,
          forms: document.forms.length,
          txt: (document.body ? document.body.innerText : '').replace(/\\s+/g,' ').slice(0,420)
        }))()""", returnByValue=True)
        v = probe.get("result", {}).get("value", {})
        print(json.dumps({k: (v.get(k) if k != 'txt' else v.get('txt', '')[:300])
                          for k in ('t', 'u', 'rs', 'inputs', 'forms', 'txt')})[:700])
        if v.get("inputs"):
            break
    shot = cmd("Page.captureScreenshot", format="png")
    data = shot.get("data", "")
    if data:
        out = HERE / "direct_page.png"
        out.write_bytes(base64.b64decode(data))
        print("screenshot:", out)
    ws.close()
finally:
    if host is not None:
        try:
            host.kill()
        except Exception:
            pass
    if had:
        bak.rename(proxy)
