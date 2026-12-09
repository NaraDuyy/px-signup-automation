"""Click Sign Up on a live classic window and record what the page/network does.

Prints: the signup request status + response head, the URL it lands on, whether a
.ROBLOSECURITY cookie appears, and the visible text right after the click. That
tells apart "created" from "error" when the form vanishes instantly.
"""
import json
import time

import requests
from websocket import create_connection

PORTS = range(9240, 9292)
FIND = """(() => {
  const u = document.getElementById('signup-username');
  const b = document.getElementById('signup-button')
        || document.querySelector('[data-testid="signup-button"]')
        || [...document.querySelectorAll('button')].find(x => /sign ?up|continue|next|create account/i.test(x.innerText));
  return JSON.stringify({
    has_u: !!u, ulen: u ? (u.value||'').length : 0,
    has_b: !!b, txt: b ? b.innerText.slice(0,20) : '',
    href: location.href.slice(0,80)
  });
})()"""


def ev(c, expr, rid):
    c.send(json.dumps({"id": rid, "method": "Runtime.evaluate",
                       "params": {"expression": expr, "returnByValue": True}}))
    while True:
        m = json.loads(c.recv())
        if m.get("id") == rid:
            return m.get("result", {}).get("result", {}).get("value")


target = None
for port in PORTS:
    try:
        lst = requests.get(f"http://127.0.0.1:{port}/json/list", timeout=2).json()
    except Exception:
        continue
    pages = [t for t in lst if t.get("type") == "page"]
    if not pages:
        continue
    c = create_connection(pages[0]["webSocketDebuggerUrl"], timeout=5)
    info = ev(c, FIND, 1)
    c.close()
    if not info:
        continue
    d = json.loads(info)
    if d["has_b"] and "/createaccount" in d["href"]:
        target = (port, pages[0]["webSocketDebuggerUrl"], d)
        print(f"window {port}: username_len={d['ulen']} button='{d['txt']}' url={d['href']}")
        if d["ulen"] > 0:
            break

if not target:
    raise SystemExit("no classic window with a sign-up button found")

port, wsurl, info = target
c = create_connection(wsurl, timeout=8)
c.send(json.dumps({"id": 10, "method": "Network.enable"}))
c.send(json.dumps({"id": 11, "method": "Runtime.enable"}))
click = """(() => {
  const b = document.getElementById('signup-button')
        || document.querySelector('[data-testid="signup-button"]')
        || [...document.querySelectorAll('button')].find(x => /sign ?up|continue|next|create account/i.test(x.innerText));
  if (!b) return 'no button';
  b.scrollIntoView({block:'center'});
  b.click();
  return 'clicked';
})()"""
print("click ->", ev(c, click, 12))

c.settimeout(1.0)
end = time.time() + 12
seen = []
while time.time() < end:
    try:
        m = json.loads(c.recv())
    except Exception:
        continue
    meth = m.get("method")
    if meth == "Network.responseReceived":
        r = m["params"]["response"]
        if any(k in r["url"] for k in ("signup", "/account", "captcha", "arkose")):
            seen.append((r["status"], r["url"][:110]))
    elif meth == "Network.requestWillBeSent":
        u = m["params"]["request"]["url"]
        if "signup" in u:
            seen.append((0, "-> " + u[:110]))

time.sleep(0.5)
print("network:")
for s, u in seen[-12:]:
    print(f"  {s} {u}")

# the event loop left a 1s socket timeout in place; a fresh socket reads state safely
c.close()
c2 = create_connection(wsurl, timeout=8)
state = None
for attempt in range(3):
    try:
        state = ev(c2, """(() => JSON.stringify({
  href: location.href.slice(0,90),
  cookie: /ROBLOSECURITY/.test(document.cookie),
  text: document.body.innerText.replace(/\\s+/g,' ').slice(0,220)
}))()""", 99 + attempt)
        if state:
            break
    except Exception:
        time.sleep(1)
c2.close()
d = json.loads(state) if state else {}
print("after:")
print("  href:", d.get("href"))
print("  cookie:", d.get("cookie"))
print("  text:", d.get("text"))
