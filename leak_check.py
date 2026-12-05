"""What does the page see that a normal Chrome would not show?

WebView2 injects chrome.webview and its client hints still say Edge/WebView2,
so a Chrome UA override alone leaves the session self-contradictory.
"""
import json
import urllib.request

import websocket

JS = r"""
(function(){
  var o = {
    webview: typeof window.chrome !== 'undefined' && window.chrome
             ? (typeof window.chrome.webview) : 'no-chrome',
    hasChrome: !!window.chrome,
    brands: navigator.userAgentData
            ? JSON.stringify(navigator.userAgentData.brands) : 'none',
    platform: navigator.userAgentData ? navigator.userAgentData.platform : 'none',
    ua: navigator.userAgent.slice(-40),
    plugins: navigator.plugins.length,
    mime: navigator.mimeTypes.length,
    webdriver: navigator.webdriver,
    dpr: window.devicePixelRatio,
    scr: screen.width + 'x' + screen.height,
    inner: innerWidth + 'x' + innerHeight
  };
  return JSON.stringify(o);
})()
"""


def call(ws, i, method, params=None):
    ws.send(json.dumps({"id": i, "method": method, "params": params or {}}))
    while True:
        m = json.loads(ws.recv())
        if m.get("id") == i:
            return m


for port in (9241, 9243, 9245):
    try:
        with urllib.request.urlopen(f"http://127.0.0.1:{port}/json/list", timeout=3) as r:
            targets = json.loads(r.read().decode())
        pages = [t for t in targets if t.get("type") == "page"]
        ws = websocket.create_connection(pages[0]["webSocketDebuggerUrl"], timeout=10)
        v = call(ws, 1, "Runtime.evaluate", {"expression": JS, "returnByValue": True})
        ws.close()
        d = json.loads(v["result"]["result"]["value"])
        print(f"[{port}] webview={d['webview']} chrome={d['hasChrome']} "
              f"webdriver={d['webdriver']} dpr={d['dpr']} scr={d['scr']} inner={d['inner']}")
        print(f"      brands={d['brands']} platform={d['platform']}")
        print(f"      plugins={d['plugins']} mime={d['mime']} ua=...{d['ua']}")
    except Exception as e:
        print(f"[{port}] ERR {type(e).__name__}: {str(e)[:60]}")
