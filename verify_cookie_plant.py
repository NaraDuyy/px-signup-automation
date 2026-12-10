"""Is the minted cookie actually landing in the browser and going out on the wire?

Mints through tiam on the pinned exit, plants with the exact CDP call base_driver
uses (Network.setCookie, domain .roblox.com, path /), then:
  1. reads the jar back with Network.getCookies  (name/domain/httpOnly/secure/expiry/size)
  2. submits the form and captures Network.requestWillBeSent for /v2/signup,
     printing only whether the Cookie header carried _px3/_pxvid/pxcts and the
     header length - never a cookie value.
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

out = solve_px("solvehub", URL, UPSTREAM, "", "PXbf8PROpW")
minted = out.get("cookies") or {}
print("minted:", {k: len(v) for k, v in minted.items()})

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
    raise TimeoutError(method)


def js(expr):
    return (cmd("Runtime.evaluate", expression=expr, returnByValue=True,
                awaitPromise=True).get("result") or {}).get("value")


cmd("Page.enable")
cmd("Runtime.enable")
cmd("Network.enable")

# --- exact base_driver plant, but with the result captured
for name, value in minted.items():
    r = cmd("Network.setCookie", name=name, value=value, domain=".roblox.com", path="/")
    print(f"setCookie {name}: success={r.get('success')}")

# --- read the jar back
jar = cmd("Network.getCookies", urls=[URL]).get("cookies") or []
print("\njar for createaccount:")
for c in jar:
    if c["name"] in ("_px3", "_pxvid", "pxcts"):
        print(f"  {c['name']:7} domain={c['domain']} httpOnly={c['httpOnly']} "
              f"secure={c['secure']} size={c['size']} expires={c.get('expires')} "
              f"session={bool(c.get('session'))}")
missing = [k for k in ("_px3", "_pxvid", "pxcts") if k not in {c["name"] for c in jar}]
print("missing_from_jar:", missing or "none")

# --- submit and watch the wire
u = "zq" + "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(11))
pw = "Aa1!" + u
js("""(() => {
  const selSet=Object.getOwnPropertyDescriptor(HTMLSelectElement.prototype,'value').set;
  const inpSet=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set;
  const fire=el=>{el.dispatchEvent(new Event('input',{bubbles:true}));el.dispatchEvent(new Event('change',{bubbles:true}));};
  const m=document.querySelector('select[name=birthdayMonth]');
  const d=document.querySelector('select[name=birthdayDay]');
  const y=document.querySelector('select[name=birthdayYear]');
  const un=document.querySelector('input[type=text]');
  const pd=document.querySelector('input[type=password]');
  if(m){selSet.call(m,'Jan');fire(m);} if(d){selSet.call(d,'01');fire(d);}
  if(y){selSet.call(y,'1991');fire(y);}
  if(un){inpSet.call(un,%s);fire(un);} if(pd){inpSet.call(pd,%s);fire(pd);}
  return 'filled';
})()""" % (json.dumps(u), json.dumps(pw)))
js("""(() => { const b=[...document.querySelectorAll('button')].find(x =>
  /^\\s*sign up\\s*$/i.test(x.innerText||'')); if(b) b.click(); return 'clicked'; })()""")

print("\noutgoing signup requests:")
t0 = time.time()
seen = 0
while time.time() - t0 < 20:
    try:
        m = json.loads(ws.recv())
    except Exception:
        break
    if m.get("method") != "Network.requestWillBeSent":
        continue
    req = (m.get("params") or {}).get("request") or {}
    url = req.get("url", "")
    if "/v2/signup" in url or "auth.roblox.com" in url:
        seen += 1
        hdr = {k.lower(): v for k, v in (req.get("headers") or {}).items()}
        ck = hdr.get("cookie", "")
        names = [n for n in ("_px3", "_pxvid", "pxcts") if f"{n}=" in ck]
        print(f"  {req.get('method')} {url[:60]} cookie_header_len={len(ck)} carries={names}")
print("requests_seen:", seen)
print("jar_after:", js("document.cookie.split(';').map(s=>s.split('=')[0].trim()).join(',')"))
d = cmd("Page.captureScreenshot", format="png")["data"]
open(f"{SHOT}/cookie_verify.png", "wb").write(base64.b64decode(d))
print("shot", f"{SHOT}/cookie_verify.png")
