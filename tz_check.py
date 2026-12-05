"""Report the timezone/locale each live page actually sees."""
import json
import urllib.request

import websocket

JS = ("JSON.stringify({tz: Intl.DateTimeFormat().resolvedOptions().timeZone,"
      " langs: navigator.languages, off: new Date().getTimezoneOffset(),"
      " url: location.href.slice(0, 60)})")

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
        ws.send(json.dumps({"id": 1, "method": "Runtime.evaluate",
                            "params": {"expression": JS, "returnByValue": True}}))
        while True:
            m = json.loads(ws.recv())
            if m.get("id") == 1:
                break
        d = json.loads(m["result"]["result"]["value"])
        ws.close()
        print(f"[{port}] tz={d['tz']:<24} off={d['off']:>4} langs={d['langs']} url={d['url']}")
    except Exception as e:
        print(f"[{port}] ERR {type(e).__name__}")
