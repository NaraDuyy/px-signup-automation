"""Hash the PX visitor id per window so we can tell if it survives restarts.

Prints port, a short hash of _pxvid, and the cookie count. Run twice with some
attempts in between: identical hashes mean the profile is carrying a stable
device identity across signups.
"""
import hashlib
import json
import urllib.request

import websocket


def call(ws, i, method, params=None):
    ws.send(json.dumps({"id": i, "method": method, "params": params or {}}))
    while True:
        m = json.loads(ws.recv())
        if m.get("id") == i:
            return m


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
    except Exception:
        continue
    vid = next((c["value"] for c in ck if c["name"] == "_pxvid"), "")
    h = hashlib.sha1(vid.encode()).hexdigest()[:10] if vid else "-"
    print(f"[{port}] pxvid={h} cookies={len(ck)}")
