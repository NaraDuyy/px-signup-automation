"""Replay the solver's artifact in full: its user-agent as well as its cookies.

The solver returns {cookies, useragent, ip, value:""}. Our integration plants only
the cookies, so the token sits in a desktop-Chrome jail while the solver minted it
in an Android UA. This arm sets the browser UA to the solver's UA before navigation,
then plants every cookie it returned and submits from page context.

Compare against the cookie-only arm: same 403 captchav2 / MODE_INVALID or not.
"""
import json
import random
import string
import sys
import time

import websocket

sys.path.insert(0, r"C:\Users\ADMIN\Desktop\roblox-account-checker")
from px_solver import load_env, solve_px  # noqa: E402

load_env()
PORT = 9335
UPSTREAM = open(r"C:/Users/ADMIN/AppData/Local/hermes/cache/scratch/one_pool.txt",
                encoding="utf-8").read().strip()
URL = "https://www.roblox.com/createaccount"

out = solve_px("solvehub", URL, UPSTREAM, "", "PXbf8PROpW")
ua = out.get("user_agent") or ""
print("minted cookies:", {k: len(v) for k, v in (out.get("cookies") or {}).items()})
print("solver_ua:", ua[:90] or "(none)")

import requests  # noqa: E402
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


cmd("Network.enable")
cmd("Page.enable")
cmd("Runtime.enable")

if ua:
    cmd("Emulation.setUserAgentOverride", userAgent=ua, acceptLanguage="en-US,en;q=0.9")
    print("ua_override_applied")

cmd("Page.navigate", url=URL)
time.sleep(8)
print("page_ua_matches:", js("navigator.userAgent") == ua, "|", str(js("navigator.userAgent"))[:60])

set_ok, set_bad = 0, []
for name, value in (out.get("cookies") or {}).items():
    r = cmd("Network.setCookie", name=name, value=value, domain=".roblox.com", path="/")
    if r.get("success"):
        set_ok += 1
    else:
        set_bad.append(name)
print(f"planted {set_ok}/{len(out.get('cookies') or {})} cookies | failed={set_bad or 'none'}")

u = "zq" + "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(11))
pw = "Aa1!" + u
body = json.dumps({"username": u, "password": pw,
                   "birthday": "1991-01-01T00:00:00.000Z", "gender": 2, "isTosAgreed": True})
res = js("""(async () => {
  const url = 'https://auth.roblox.com/v2/signup';
  const send = (tok) => fetch(url, {method:'POST', credentials:'include',
      headers: Object.assign({'Content-Type':'application/json'}, tok ? {'X-CSRF-TOKEN': tok} : {}),
      body: %s});
  let r = await send(null); const tok = r.headers.get('x-csrf-token');
  if (r.status === 403 && tok) r = await send(tok);
  return JSON.stringify({status: r.status, type: r.headers.get('rblx-challenge-type'),
                         body: (await r.text()).slice(0,120)});
})()""" % json.dumps(body))
print("submit_with_solver_ua:", res)
print("username:", u)
time.sleep(3)
print("validate:", js("""(async () => {
  const r = await fetch('https://auth.roblox.com/v1/usernames/validate?username=%s&birthday=1991-01-01T00:00:00.000Z&context=Signup', {credentials:'include'});
  const j = await r.json(); return JSON.stringify({code: j.code, msg: j.message});
})()""" % u))
