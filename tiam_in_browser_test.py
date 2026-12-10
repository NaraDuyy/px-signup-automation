"""With tiam's cookies planted in a real browser, does the hold still appear?

Mints _px3/_pxvid/pxcts through the same pinned exit the browser is using, injects
them via CDP Network.setCookie, reloads, fills the classic form and submits.
If the widget is gone and the POST goes through, tiam replaces the need to solve.
If the widget still appears, a credit does not remove the page-level challenge.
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
PORT = 9334
SHOT = r"C:/Users/ADMIN/AppData/Local/hermes/cache/scratch"
PROXY = "http://127.0.0.1:8899"
UPSTREAM = open(r"C:/Users/ADMIN/AppData/Local/hermes/cache/scratch/one_pool.txt",
                encoding="utf-8").read().strip()
URL = "https://www.roblox.com/createaccount"
NOPROXY = {"http": None, "https": None}

out = solve_px("solvehub", URL, UPSTREAM, "", "PXbf8PROpW")
print("minted:", sorted(out.get("cookies") or {}))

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


def shot(name):
    d = cmd("Page.captureScreenshot", format="png")["data"]
    p = f"{SHOT}/{name}"
    open(p, "wb").write(base64.b64decode(d))
    print("shot", p)


cmd("Page.enable")
cmd("Runtime.enable")
cmd("Network.enable")

for k, v in (out.get("cookies") or {}).items():
    r = cmd("Network.setCookie", name=k, value=v, domain=".roblox.com", path="/",
            secure=True, httpOnly=(k == "_px3"))
    print("cookie", k, "set:", r.get("success"))
print("in_browser:", js("document.cookie.split(';').map(s=>s.split('=')[0].trim()).join(',')"))

cmd("Page.reload", ignoreCache=False)
time.sleep(9)

u = "zq" + "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(11))
pw = "Aa1!" + u
print("creds:", u)
print("fill:", js("""(() => {
  const selSet = Object.getOwnPropertyDescriptor(HTMLSelectElement.prototype,'value').set;
  const inpSet = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set;
  const fire = el => { el.dispatchEvent(new Event('input',{bubbles:true}));
                       el.dispatchEvent(new Event('change',{bubbles:true})); };
  const m=document.querySelector('select[name=birthdayMonth]');
  const d=document.querySelector('select[name=birthdayDay]');
  const y=document.querySelector('select[name=birthdayYear]');
  const un=document.querySelector('input[name=username]');
  const pd=document.querySelector('input[type=password]');
  if(m){selSet.call(m,'Jan');fire(m);} if(d){selSet.call(d,'01');fire(d);}
  if(y){selSet.call(y,'1991');fire(y);}
  if(un){inpSet.call(un,%s);fire(un);} if(pd){inpSet.call(pd,%s);fire(pd);}
  return JSON.stringify({m:m&&m.value,u:un&&un.value.length,p:pd&&pd.value.length});
})()""" % (json.dumps(u), json.dumps(pw))))

time.sleep(1)
print("click:", js("""(() => { const b=[...document.querySelectorAll('button')].find(x =>
  /^\\s*sign up\\s*$/i.test(x.innerText||'')); if(!b) return 'no-button'; b.click(); return 'clicked'; })()"""))
time.sleep(4)
shot("tiam_cookie_after_click.png")
print("widget_present:", js("""(() => (document.body.innerText||'').toLowerCase().includes('hold the button'))()"""))
time.sleep(10)
shot("tiam_cookie_final.png")
print("state:", str(js("(document.body.innerText||'').slice(0,220)")).replace("\n", " | ")[:220])
print("hits:", js("""(() => { const t=(document.body.innerText||'').toLowerCase(); const h=[];
 ['hold the button','please try again','unknown error','something went wrong','too many','welcome']
 .forEach(k=>{ if(t.includes(k)) h.push(k); }); return h.join(',') || 'none'; })()"""))
