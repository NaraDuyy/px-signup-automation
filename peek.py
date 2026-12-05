"""Peek at every live WebView2 CDP target: screenshot + visible text + URL.

Runs on the host (session 0 is fine - CDP is plain TCP).
Writes C:\\px-signup\\shots\\p<port>.png and prints one line per window.
"""
import base64
import json
import os
import urllib.request

import websocket

OUT = r"C:\px-signup\shots"
os.makedirs(OUT, exist_ok=True)

JS = r"""
(function(){
  var t = (document.body ? document.body.innerText : '').replace(/\s+/g,' ').trim();
  var px = '';
  try {
    var el = document.querySelector('#px-captcha, iframe[src*="px"], div[class*="px-"]');
    if (el) px = (el.innerText || el.className || 'px-node').slice(0, 120);
  } catch(e) {}
  return JSON.stringify({
    url: location.href,
    title: document.title,
    text: t.slice(0, 500),
    px: px
  });
})()
"""


def call(ws, i, method, params=None):
    ws.send(json.dumps({"id": i, "method": method, "params": params or {}}))
    while True:
        m = json.loads(ws.recv())
        if m.get("id") == i:
            return m


found = 0
for port in range(9225, 9270):
    try:
        with urllib.request.urlopen(f"http://127.0.0.1:{port}/json/list", timeout=3) as r:
            targets = json.loads(r.read().decode())
    except Exception:
        continue
    pages = [t for t in targets if t.get("type") == "page"]
    if not pages:
        continue
    t = pages[0]
    found += 1
    tag = f"p{port}"
    try:
        ws = websocket.create_connection(t["webSocketDebuggerUrl"], timeout=15)
        call(ws, 1, "Page.enable")
        shot = call(ws, 2, "Page.captureScreenshot", {"format": "png"})
        data = shot.get("result", {}).get("data")
        if data:
            with open(os.path.join(OUT, tag + ".png"), "wb") as f:
                f.write(base64.b64decode(data))
        info = call(ws, 3, "Runtime.evaluate",
                    {"expression": JS, "returnByValue": True})
        val = info.get("result", {}).get("result", {}).get("value") or "{}"
        d = json.loads(val)
        ws.close()
        txt = d.get("text", "")
        px = d.get("px", "")
        print(f"[{tag}] {d.get('url','')[:70]}")
        print(f"      title={d.get('title','')[:60]!r} px={px[:60]!r}")
        print(f"      text={txt[:240]}")
    except Exception as e:
        print(f"[{tag}] ERROR {type(e).__name__}: {str(e)[:90]}")

print("targets:", found)
