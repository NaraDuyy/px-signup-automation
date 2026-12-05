"""What identity does a live window carry across attempts?

Reads the persistent cookie jar per CDP target: PX's visitor id, Roblox session
cookies, and how old the PX cookie is.
"""
import json
import time
import urllib.request

import websocket


def call(ws, i, method, params=None):
    ws.send(json.dumps({"id": i, "method": method, "params": params or {}}))
    while True:
        m = json.loads(ws.recv())
        if m.get("id") == i:
            return m


now = time.time()
for port in range(9225, 9270):
    try:
        with urllib.request.urlopen(f"http://127.0.0.1:{port}/json/list", timeout=3) as r:
            targets = json.loads(r.read().decode())
    except Exception:
        continue
    pages = [t for t in targets if t.get("type") == "page"]
    if not pages:
        continue
    try:
        ws = websocket.create_connection(pages[0]["webSocketDebuggerUrl"], timeout=10)
        call(ws, 1, "Network.enable")
        r = call(ws, 2, "Network.getAllCookies")
        ck = r.get("result", {}).get("cookies", [])
        ws.close()
    except Exception as e:
        print(f"[{port}] ERR {type(e).__name__}")
        continue
    px = [c for c in ck if c["name"].startswith("_px")]
    rb = [c for c in ck if c["name"] in (".ROBLOSECURITY", "RBXSessionTracker",
                                         "rblx-rum", "_gcl_au")]
    parts = []
    for c in px:
        age = ""
        if c.get("creation"):
            age = f" age={(now - c['creation'])/60:.0f}m"
        same = "session" if not c.get("session") else "persist"
        parts.append(f"{c['name']}({c['domain']},{same}{age})")
    print(f"[{port}] cookies={len(ck)} px=[{', '.join(parts) or 'none'}] "
          f"roblox=[{', '.join(c['name'] for c in rb) or 'none'}]")
