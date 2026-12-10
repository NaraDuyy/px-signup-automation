"""Finish the classic signup form in the live Chrome and photograph the refusal.

Dumps the real <select> option values first (so month/day are set by index rather
than guessed), fills username + password, presses Sign Up, and captures the page
before and after the request.
"""
import base64
import json
import random
import string
import time

import requests
import websocket

PORT = 9334
SHOT = r"C:/Users/ADMIN/AppData/Local/hermes/cache/scratch"
t = next(x for x in requests.get(f"http://127.0.0.1:{PORT}/json", timeout=10,
                                 proxies={"http": None, "https": None}).json()
         if x.get("type") == "page")
ws = websocket.create_connection(t["webSocketDebuggerUrl"], timeout=45, suppress_origin=True)
_i = [0]


def cmd(method, **params):
    _i[0] += 1
    ws.send(json.dumps({"id": _i[0], "method": method, "params": params}))
    t0 = time.time()
    while time.time() - t0 < 45:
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
print("url:", js("location.href"))
print("selects:", js("""JSON.stringify([...document.querySelectorAll('select')].map(s =>
  ({n:s.name, opts:[...s.options].slice(0,4).map(o=>o.value+'|'+o.text), count:s.options.length})))"""))

u = "zq" + "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(11))
pw = "Aa1!" + u
print("creds:", u)

res = js("""(() => {
  const sels = [...document.querySelectorAll('select')];
  const pick = (el, i) => { if (!el || el.options.length <= i) return 'short';
    el.selectedIndex = i;
    el.dispatchEvent(new Event('input',{bubbles:true}));
    el.dispatchEvent(new Event('change',{bubbles:true}));
    return el.options[el.selectedIndex].text; };
  const m = pick(sels[0], 1);            // first real month
  const d = pick(sels[1], 1);            // first real day
  const y = [...sels[2].options].find(o => o.text === '1991');
  if (y) { sels[2].selectedIndex = [...sels[2].options].indexOf(y);
           sels[2].dispatchEvent(new Event('change',{bubbles:true})); }
  const setv = (el, v) => { if (!el) return false;
    Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set.call(el, v);
    el.dispatchEvent(new Event('input',{bubbles:true}));
    el.dispatchEvent(new Event('change',{bubbles:true}));
    return el.value === v; };
  const user = document.querySelector('input[name=username]') || document.querySelectorAll('input[type=text]')[0];
  const pass = document.querySelector('input[type=password]');
  const okU = setv(user, %s); const okP = setv(pass, %s);
  return JSON.stringify({month:m, day:d, year: y ? y.text : 'missing', okU, okP});
})()""" % (json.dumps(u), json.dumps(pw)))
print("fill:", res)
time.sleep(1)
shot("classic_filled.png")
print("inline_error:", js("""(() => { const el=[...document.querySelectorAll('*')].find(x =>
  x.children.length===0 && /must be set|required|invalid/i.test(x.textContent||''));
  return el ? el.textContent.trim().slice(0,80) : 'none'; })()"""))

js("""(() => { const b=[...document.querySelectorAll('button')].find(x =>
  /^\\s*sign up\\s*$/i.test(x.innerText||'')); if (b) { b.click(); return 'clicked'; }
  return 'no-button'; })()""")
time.sleep(12)
shot("classic_after_signup.png")
print("after_text:", str(js("(document.body.innerText||'').slice(0,500)")).replace("\n", " | ")[:500])
print("dialogs:", js("""(() => { const t=document.body.innerText||'';
  const hits=[]; ['unknown error','something went wrong','try again','too many','challenge','verify']
    .forEach(k => { if (t.toLowerCase().includes(k)) hits.push(k); }); return hits.join(','); })()"""))
