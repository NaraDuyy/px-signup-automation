"""Count, per live window, whether the PX hold-button challenge and the
passkey screen are present right now."""
import json
import time

import requests
import websocket

PORTS = list(range(9240, 9254))

JS = r"""(() => {
  const t = ((document.body && document.body.innerText) || '').toLowerCase();
  const px = document.querySelector('#px-captcha, [id^="px-iframe-"], [id^="px-ri-"]');
  const vis = px ? (px.getBoundingClientRect().width > 0 &&
                    getComputedStyle(px).display !== 'none' &&
                    !/hidden/.test(px.className || '')) : false;
  return JSON.stringify({
    url: location.href.slice(0, 45),
    px: !!px,
    px_visible: vis,
    hold_text: /hold/.test(t),
    verify_text: /verify you are human|are you a human/.test(t),
    passkey: /passkey/.test(t),
    snippet: t.replace(/\s+/g, ' ').slice(0, 55)
  });
})()"""


def evaljs(port, expr):
    lst = requests.get("http://127.0.0.1:%d/json/list" % port, timeout=3).json()
    pg = next((x for x in lst if x.get("type") == "page"), None)
    if not pg:
        return None
    ws = websocket.create_connection(pg["webSocketDebuggerUrl"], timeout=6)
    try:
        ws.send(json.dumps({"id": 1, "method": "Runtime.evaluate",
                            "params": {"expression": expr, "returnByValue": True}}))
        while True:
            m = json.loads(ws.recv())
            if m.get("id") == 1:
                return m.get("result", {}).get("result", {}).get("value")
    finally:
        ws.close()


tot = px_any = hold = verify = passkey = 0
for port in PORTS:
    try:
        val = evaljs(port, JS)
    except Exception as e:
        print("%d  (no window)" % port)
        continue
    if not val:
        continue
    d = json.loads(val)
    tot += 1
    px_any += 1 if d["px"] else 0
    hold += 1 if d["hold_text"] else 0
    verify += 1 if d["verify_text"] else 0
    passkey += 1 if d["passkey"] else 0
    print("%d px=%-5s vis=%-5s hold=%-5s passkey=%-5s %s"
          % (port, d["px"], d["px_visible"], d["hold_text"], d["passkey"],
             d["snippet"]))
print("--- windows=%d  px_node=%d  hold_text=%d  verify_text=%d  passkey=%d"
      % (tot, px_any, hold, verify, passkey))
