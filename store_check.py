"""Does anything in the persistent profile carry an identity between attempts?
Reads localStorage keys and the cookie names that are NOT session-scoped."""
import json
import urllib.request

import websocket


def call(ws, i, method, params=None):
    ws.send(json.dumps({"id": i, "method": method, "params": params or {}}))
    while True:
        m = json.loads(ws.recv())
        if m.get("id") == i:
            return m


JS = "JSON.stringify({ls: Object.keys(localStorage), ss: Object.keys(sessionStorage), n: localStorage.length})"

for port in (9240, 9241, 9243, 9245):
    try:
        with urllib.request.urlopen(f"http://127.0.0.1:{port}/json/list", timeout=3) as r:
            targets = json.loads(r.read().decode())
        pages = [t for t in targets if t.get("type") == "page"]
        ws = websocket.create_connection(pages[0]["webSocketDebuggerUrl"], timeout=10)
        call(ws, 1, "Network.enable")
        info = call(ws, 2, "Runtime.evaluate", {"expression": JS, "returnByValue": True})
        ck = call(ws, 3, "Network.getAllCookies").get("result", {}).get("cookies", [])
        ws.close()
        d = json.loads(info["result"]["result"]["value"])
        persist = [c["name"] for c in ck if c.get("expires", -1) and c["expires"] > 0]
        print(f"[{port}] ls_keys={d['ls']} ss_keys={d['ss']}")
        print(f"      persistent_cookies={persist}")
    except Exception as e:
        print(f"[{port}] ERR {type(e).__name__}: {str(e)[:60]}")
