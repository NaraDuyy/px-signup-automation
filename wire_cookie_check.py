"""Does the signup POST actually carry the planted PX cookies on the wire?

Mints, plants, then issues the signup POST from page context with
credentials:'include' - the same shape the site's own JS uses - and captures
Network.requestWillBeSentExtraInfo, which is where CDP reports the real Cookie
header (requestWillBeSent omits it). Prints cookie NAMES present and header
length; never a value.
"""
import base64
import json
import random
import string
import sys
import time

import requests
import websocket

sys.path.insert(0, r"C:\Users\ADMIN\Desktop\roblox-account-checker")
from px_solver import load_env, solve_px  # noqa: E402

load_env()
PORT = 9335
SHOT = r"C:/Users/ADMIN/AppData/Local/hermes/cache/scratch"
UPSTREAM = open(f"{SHOT}/one_pool.txt", encoding="utf-8").read().strip()
URL = "https://www.roblox.com/createaccount"
NOPROXY = {"http": None, "https": None}
EVENTS = []

out = solve_px("solvehub", URL, UPSTREAM, "", "PXbf8PROpW")
print("minted:", {k: len(v) for k, v in (out.get("cookies") or {}).items()})

t = next(x for x in requests.get(f"http://127.0.0.1:{PORT}/json", timeout=10,
                                 proxies=NOPROXY).json() if x.get("type") == "page")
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
        if m.get("method"):
            EVENTS.append(m)
    raise TimeoutError(method)


def js(expr):
    return (cmd("Runtime.evaluate", expression=expr, returnByValue=True,
                awaitPromise=True).get("result") or {}).get("value")


def pump(sec):
    t0 = time.time()
    while time.time() - t0 < sec:
        try:
            ws.settimeout(1.0)
            m = json.loads(ws.recv())
        except Exception:
            continue
        if m.get("method"):
            EVENTS.append(m)


cmd("Network.enable")
cmd("Page.enable")
cmd("Runtime.enable")

for name, value in (out.get("cookies") or {}).items():
    r = cmd("Network.setCookie", name=name, value=value, domain=".roblox.com", path="/")
    print("setCookie", name, r.get("success"))

jar = {c["name"] for c in (cmd("Network.getCookies", urls=[URL]).get("cookies") or [])}
print("jar_has:", sorted(jar & set(out.get("cookies") or {})) )

u = "zq" + "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(11))
pw = "Aa1!" + u
body = json.dumps({"username": u, "password": pw,
                   "birthday": "1991-01-01T00:00:00.000Z", "gender": 2, "isTosAgreed": True})

print("posting from page context...")
res = js("""(async () => {
  const url = 'https://auth.roblox.com/v2/signup';
  const body = %s;
  const send = (tok) => fetch(url, {method:'POST', credentials:'include',
      headers: Object.assign({'Content-Type':'application/json'}, tok ? {'X-CSRF-TOKEN': tok} : {}),
      body});
  let r = await send(null);
  let tok = r.headers.get('x-csrf-token');
  let second = null;
  if (r.status === 403 && tok) { const r2 = await send(tok); second = r2.status; r = r2; }
  const md = r.headers.get('rblx-challenge-metadata');
  let mode = null;
  try { if (md) { const p = atob(md.replace(/-/g,'+').replace(/_/g,'/')) + '==='.slice(0,4);
    mode = JSON.parse(decodeURIComponent(escape(p))).mode; } } catch(e) {}
  return JSON.stringify({status: r.status, csrf_present: !!tok, second_status: second,
                         challenge_type: r.headers.get('rblx-challenge-type'),
                         mode: mode, body: (await r.text()).slice(0,90)});
})()""" % json.dumps(body))
print("page_fetch:", res)
pump(6)

ids = {}
for e in EVENTS:
    p = e.get("params") or {}
    if e["method"] == "Network.requestWillBeSent" and "/v2/signup" in (p.get("request") or {}).get("url", ""):
        ids[p["requestId"]] = (p.get("request") or {}).get("method")

print("\nsignup requests:", len(ids))
for rid, method in ids.items():
    cookie = None
    for e in EVENTS:
        if e["method"] == "Network.requestWillBeSentExtraInfo":
            p = e.get("params") or {}
            if p.get("requestId") == rid:
                hdr = {k.lower(): v for k, v in (p.get("headers") or {}).items()}
                cookie = hdr.get("cookie")
    if cookie is None:
        print(f"  {method} {rid[:8]} cookie_header=NOT_REPORTED")
    else:
        names = [n for n in ("_px3", "_pxvid", "pxcts") if f"{n}=" in cookie]
        print(f"  {method} {rid[:8]} cookie_len={len(cookie)} carries={names}")

d = cmd("Page.captureScreenshot", format="png")["data"]
open(f"{SHOT}/wire_check.png", "wb").write(base64.b64decode(d))
