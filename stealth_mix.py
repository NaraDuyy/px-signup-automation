"""Count how many live windows are running un-stealthed (raw Edge WebView2)."""
import json
import urllib.request

import websocket

JS = ("JSON.stringify({ua: navigator.userAgent.indexOf('Edg/') > -1 ? 'edge' : 'chrome',"
      " brands: navigator.userAgentData ? navigator.userAgentData.brands.length : -1,"
      " plat: navigator.userAgentData ? navigator.userAgentData.platform : 'none',"
      " wv: typeof (window.chrome && window.chrome.webview),"
      " url: location.href.slice(0, 46)})")

raw = 0
stealth = 0
for port in range(9225, 9270):
    try:
        with urllib.request.urlopen(f"http://127.0.0.1:{port}/json/list", timeout=3) as r:
            targets = json.loads(r.read().decode())
        pages = [t for t in targets if t.get("type") == "page"]
        if not pages:
            continue
        ws = websocket.create_connection(pages[0]["webSocketDebuggerUrl"], timeout=8)
        ws.send(json.dumps({"id": 1, "method": "Runtime.evaluate",
                            "params": {"expression": JS, "returnByValue": True}}))
        while True:
            m = json.loads(ws.recv())
            if m.get("id") == 1:
                break
        d = json.loads(m["result"]["result"]["value"])
        ws.close()
    except Exception:
        continue
    if d["ua"] == "edge":
        raw += 1
    else:
        stealth += 1
    print(f"[{port}] {d['ua']:<7} brands={d['brands']} plat={d['plat']!r} wv={d['wv']} {d['url']}")
print(f"\nraw Edge WebView2: {raw}   stealthed: {stealth}")
