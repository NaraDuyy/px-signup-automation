"""Launch the client with the ticket the BROWSER minted (from the Play iframe).

The page emits roblox-player:... inside an iframe after a real click; the OS
protocol handler never fires from an iframe, so we lift that exact URI and hand
it to the executable ourselves. That ticket was issued by the page with the
browser's own anti-automation state attached.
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

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 9411
ROOT = pathlib.Path(r"HERE_PLACEHOLDER")

tabs = requests.get("http://127.0.0.1:%d/json/list" % PORT, timeout=6).json()
page = next(x for x in tabs if x.get("type") == "page")
ws = websocket.create_connection(page["webSocketDebuggerUrl"], timeout=30)
ws.send(json.dumps({"id": 1, "method": "Runtime.evaluate", "params": {
    "expression": "JSON.stringify([...document.querySelectorAll('iframe')]"
                  ".map(f => f.src || '').filter(s => s.indexOf('roblox-player') === 0))",
    "returnByValue": True}}))
uri = None
while True:
    m = json.loads(ws.recv())
    if m.get("id") == 1:
        val = (m.get("result", {}).get("result") or {}).get("value") or "[]"
        arr = json.loads(val)
        uri = arr[0] if arr else None
        break
print("launch uri found:", bool(uri), "len:", len(uri or ""))
if not uri:
    raise SystemExit("no launch uri on the page -- click Play again")

cands = []
for root in (pathlib.Path(r"C:/Program Files/Roblox/Versions"),
             pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "Versions"):
    cands += list(root.glob("version-*/RobloxPlayerBeta.exe"))
cands.sort(key=lambda p: p.stat().st_mtime, reverse=True)
exe = cands[0]
print("client:", exe.name)

before = {p.name for p in pathlib.Path(os.environ["LOCALAPPDATA"], "Roblox", "logs").glob("*.log")}
proc = subprocess.Popen([str(exe), uri], close_fds=True)
print("launched pid:", proc.pid)

logs = pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox" / "logs"
newest, deadline = None, time.time() + 90
while time.time() < deadline:
    time.sleep(3)
    fresh = [p for p in logs.glob("*.log") if p.name not in before]
    if fresh:
        newest = max(fresh, key=lambda p: p.stat().st_mtime)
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
