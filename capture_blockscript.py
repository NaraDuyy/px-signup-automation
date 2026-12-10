"""Capture the real blockScript the page fetches when it raises the hold widget.

PX embeds the captcha script with ?a=&u=&v=&m=&b=&h= in the URL; b/h are signed and
cannot be synthesised. Network.enable, drive the form until the widget appears, then
print every captcha.px-cdn.net request in full.
"""
import json
import random
import string
import time

import requests
import websocket

PORT = 9335
URL = "https://www.roblox.com/createaccount"
EV = []

t = next(x for x in requests.get(f"http://127.0.0.1:{PORT}/json", timeout=10,
                                 proxies={"http": None, "https": None}).json()
         if x.get("type") == "page")
ws = websocket.create_connection(t["webSocketDebuggerUrl"], timeout=90, suppress_origin=True)
_i = [0]


def cmd(method, **params):
    _i[0] += 1
    ws.send(json.dumps({"id": _i[0], "method": method, "params": params}))
    t0 = time.time()
    while time.time() - t0 < 90:
        m = json.loads(ws.recv())
        if m.get("id") == _i[0]:
            return m.get("result", {})
        if m.get("method"):
            EV.append(m)
    raise TimeoutError(method)


def js(expr):
    return (cmd("Runtime.evaluate", expression=expr, returnByValue=True,
                awaitPromise=True).get("result") or {}).get("value")


cmd("Network.enable")
cmd("Page.enable")
cmd("Runtime.enable")
cmd("Page.navigate", url=URL)
time.sleep(9)
build = js("(() => document.querySelector('select[name=birthdayMonth]') ? 'classic' : 'wizard')()")
print("build:", build, "| title:", str(js("document.title"))[:60])

u = "zq" + "".join(random.choice(string.ascii_lowercase + string.digits) for _ in range(11))
pw = "Aa1!" + u
if build == "classic":
    js("""(() => {
      const ss=Object.getOwnPropertyDescriptor(HTMLSelectElement.prototype,'value').set;
      const is=Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,'value').set;
      const fire=el=>{el.dispatchEvent(new Event('input',{bubbles:true}));el.dispatchEvent(new Event('change',{bubbles:true}));};
      const m=document.querySelector('select[name=birthdayMonth]'), d=document.querySelector('select[name=birthdayDay]'), y=document.querySelector('select[name=birthdayYear]');
      if(m){ss.call(m,'Jan');fire(m);} if(d){ss.call(d,'01');fire(d);} if(y){ss.call(y,'1991');fire(y);}
      const un=document.querySelector('input[type=text]'), pd=document.querySelector('input[type=password]');
      if(un){is.call(un,%s);fire(un);} if(pd){is.call(pd,%s);fire(pd);} return 1; })()""" % (json.dumps(u), json.dumps(pw)))
    js("""(() => { const b=[...document.querySelectorAll('button')].find(x=>/^\\s*sign up\\s*$/i.test(x.innerText||'')); if(b){b.click(); return 'clicked';} return 'no-button'; })()""")
else:
    # wizard: birthday selects are react-controlled; try native setter on them too
    js("""(() => {
      const ss=Object.getOwnPropertyDescriptor(HTMLSelectElement.prototype,'value').set;
      const fire=el=>{el.dispatchEvent(new Event('input',{bubbles:true}));el.dispatchEvent(new Event('change',{bubbles:true}));};
      document.querySelectorAll('select').forEach((s,i)=>{ ss.call(s, i===0?'Jan':i===1?'01':'1991'); fire(s); });
      return document.querySelectorAll('select').length; })()""")
    js("""(() => { const b=[...document.querySelectorAll('button')].find(x=>/continue/i.test(x.innerText||'')); if(b)b.click(); return 1; })()""")

# watch for 30 s
t0 = time.time()
while time.time() - t0 < 30:
    try:
        ws.settimeout(1.0)
        m = json.loads(ws.recv())
    except Exception:
        continue
    if m.get("method"):
        EV.append(m)

hits = {}
for e in EV:
    if e["method"] == "Network.requestWillBeSent":
        u2 = (e["params"].get("request") or {}).get("url", "")
        if "px-cdn.net" in u2 or "captcha" in u2 or "collector" in u2:
            hits[u2.split("?")[0]] = u2
print("captured:", len(hits))
for k, v in hits.items():
    print(" ", k, "\n   QUERY:", v.split("?", 1)[1][:400] if "?" in v else "(none)")

print("widget_text:", str(js("document.body.innerText.slice(0,0) || (document.body.innerText.match(/hold the button|Verify you|Sign Up|Birthday/g)||[]).join(',')"))[:120])
print("username:", u)
