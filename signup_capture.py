"""Click Sign Up and read the RESPONSE BODY of the signup + captcha calls."""
import json
import time

import requests
from websocket import create_connection

FIND = """(() => {
  const b = document.getElementById('signup-button')
        || document.querySelector('[data-testid="signup-button"]')
        || [...document.querySelectorAll('button')].find(x => /sign ?up|continue|next|create account/i.test(x.innerText));
  const u = document.getElementById('signup-username');
  return JSON.stringify({has_b: !!b, bt: b ? b.innerText.slice(0,18) : '',
                         ulen: u ? (u.value||'').length : 0,
                         href: location.href.slice(0,70)});
})()"""
CLICK = """(() => {
  const b = document.getElementById('signup-button')
        || [...document.querySelectorAll('button')].find(x => /sign ?up/i.test(x.innerText));
  if (!b) return 'no button';
  b.click(); return 'clicked';
})()"""


def call(c, method, params, rid, timeout=6):
    c.send(json.dumps({"id": rid, "method": method, "params": params}))
    c.settimeout(timeout)
    while True:
        m = json.loads(c.recv())
        if m.get("id") == rid:
            return m.get("result", {})


target = None
for port in range(9240, 9292):
    try:
        lst = requests.get(f"http://127.0.0.1:{port}/json/list", timeout=4).json()
    except Exception:
        continue
    pages = [t for t in lst if t.get("type") == "page"]
    if not pages:
        continue
    if "/createaccount" not in pages[0].get("url", ""):
        continue
    c = create_connection(pages[0]["webSocketDebuggerUrl"], timeout=6)
    out = call(c, "Runtime.evaluate", {"expression": FIND, "returnByValue": True}, 1)
    c.close()
    try:
        d = json.loads(out["result"]["value"])
    except Exception:
        continue
    if d["has_b"] and d["ulen"] > 0:
        target = (port, pages[0]["webSocketDebuggerUrl"], d)
        break

if not target:
    raise SystemExit("no sign-up window found")

port, wsurl, d = target
print(f"window {port}: button='{d.get('bt')}' username_len={d['ulen']}")

c = create_connection(wsurl, timeout=8)
c.send(json.dumps({"id": 5, "method": "Network.enable"}))
c.settimeout(6)
while True:
    m = json.loads(c.recv())
    if m.get("id") == 5:
        break
print("click:", call(c, "Runtime.evaluate", {"expression": CLICK, "returnByValue": True}, 6)
      .get("result", {}).get("value"))

c.settimeout(1.0)
end = time.time() + 14
calls = []
while time.time() < end:
    try:
        m = json.loads(c.recv())
    except Exception:
        continue
    if m.get("method") == "Network.responseReceived":
        r = m["params"]["response"]
        if "signup" in r["url"] or "/v2/captcha" in r["url"]:
            calls.append((m["params"]["requestId"], r["status"], r["url"]))

print("captured calls:", len(calls))
for rid, status, url in calls[-4:]:
    body = ""
    try:
        res = call(c, "Network.getResponseBody", {"requestId": rid}, 90, timeout=4)
        body = (res.get("body") or "")[:280]
    except Exception as exc:
        body = f"<body unavailable: {type(exc).__name__}>"
    print(f"  {status} {url[:70]}")
    print(f"    body: {body}")

state = call(c, "Runtime.evaluate", {"expression": """(() => JSON.stringify({
  href: location.href.slice(0,80),
  cookie: /ROBLOSECURITY/.test(document.cookie),
  text: document.body.innerText.replace(/\\s+/g,' ').slice(0,180)
}))()""", "returnByValue": True}, 99, timeout=6)
d = json.loads(state["result"]["value"]) if state else {}
print("after: href=", d.get("href"), "cookie=", d.get("cookie"))
print("  text:", d.get("text"))
c.close()
