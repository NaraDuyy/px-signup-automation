"""Press the PX 'Press and hold' button with real (trusted) input events and
photograph what happens. This is the experiment the fleet never ran: the driver
abandons on sight of this widget.

Uses CDP Input.dispatchMouseEvent, so the page sees isTrusted=true events, with a
small tremor during the hold the way a hand moves.
"""
import base64
import json
import time

import requests
import websocket

PORT = 9334
SHOT = r"C:/Users/ADMIN/AppData/Local/hermes/cache/scratch"
t = next(x for x in requests.get(f"http://127.0.0.1:{PORT}/json", timeout=10,
                                 proxies={"http": None, "https": None}).json()
         if x.get("type") == "page")
ws = websocket.create_connection(t["webSocketDebuggerUrl"], timeout=60, suppress_origin=True)
_i = [0]


def cmd(method, **params):
    _i[0] += 1
    ws.send(json.dumps({"id": _i[0], "method": method, "params": params}))
    t0 = time.time()
    while time.time() - t0 < 60:
        m = json.loads(ws.recv())
        if m.get("id") == _i[0]:
            return m.get("result", {})
    raise TimeoutError(method)


def js(expr):
    return (cmd("Runtime.evaluate", expression=expr, returnByValue=True,
                awaitPromise=True).get("result") or {}).get("value")


def shot(name):
    d = cmd("Page.captureScreenshot", format="png")["data"]
    p = f"{SHOT}/{name}"
    open(p, "wb").write(base64.b64decode(d))
    print("shot", p)


cmd("Page.enable")
cmd("Runtime.enable")

rect = js("""(() => { const b=[...document.querySelectorAll('button,div')].find(x =>
  /press and hold/i.test((x.innerText||'').trim()) && x.getBoundingClientRect().width < 600);
  if (!b) return null; const r=b.getBoundingClientRect();
  return JSON.stringify({x: Math.round(r.x+r.width/2), y: Math.round(r.y+r.height/2),
                         w: Math.round(r.width), h: Math.round(r.height)}); })()""")
print("button_rect:", rect)
if not rect:
    raise SystemExit("no hold button found")
p = json.loads(rect)
x, y = p["x"], p["y"]

cmd("Input.dispatchMouseEvent", type="mouseMoved", x=x - 40, y=y + 25, button="none")
time.sleep(0.2)
cmd("Input.dispatchMouseEvent", type="mouseMoved", x=x, y=y, button="none")
time.sleep(0.25)
cmd("Input.dispatchMouseEvent", type="mousePressed", x=x, y=y, button="left",
    buttons=1, clickCount=1)
print("pressed at", x, y)

t0 = time.time()
k = 0
while time.time() - t0 < 11:
    k += 1
    dx = (k % 3) - 1
    dy = ((k * 7) % 3) - 1
    cmd("Input.dispatchMouseEvent", type="mouseMoved", x=x + dx, y=y + dy,
        button="left", buttons=1)
    time.sleep(0.35)
print("held for", round(time.time() - t0, 1), "s with", k, "tremor moves")
cmd("Input.dispatchMouseEvent", type="mouseReleased", x=x + dx, y=y + dy,
    button="left", buttons=0, clickCount=1)
time.sleep(1.5)
shot("hold_after_press.png")

print("widget_still_up:", js("""(() => { const t=(document.body.innerText||'').toLowerCase();
  return t.includes('hold the button') || t.includes('press and hold'); })()"""))
time.sleep(9)
shot("hold_after_wait.png")
print("widget_now:", js("""(() => { const t=(document.body.innerText||'').toLowerCase();
  const h=[]; ['hold the button','press and hold','unknown error','something went wrong',
  'try again','too many','verify','sign up'].forEach(k=>{ if(t.includes(k)) h.push(k); });
  return h.join(','); })()"""))
print("title:", js("document.title"))
