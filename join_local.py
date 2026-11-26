"""Local join probe: boot WebView2 on a BR exit, plant the account cookie,
open the game page, click Play, and report what happens (captcha or launch).

Usage:
    python join_local.py --user <Name> --place 920587237 [--port 9231]

It never prints the cookie. On a captcha it prints the Arkose public key and
blob (what a FunCaptcha/RobloxCaptchaTask solver needs).
"""
import argparse
import json
import os
import pathlib
import re
import subprocess
import sys
import time

import requests
import websocket

HERE = pathlib.Path(__file__).resolve().parent
PY = sys.executable
PORT = 9231


def cdp_alive(port):
    try:
        return requests.get(f"http://127.0.0.1:{port}/json/list", timeout=2).status_code == 200
    except Exception:
        return False


class CDP:
    def __init__(self, port):
        targets = requests.get(f"http://127.0.0.1:{port}/json/list", timeout=10).json()
        page = next(t for t in targets if t.get("type") == "page")
        self.ws = websocket.create_connection(page["webSocketDebuggerUrl"], timeout=20)
        self.i = 0

    def rpc(self, method, params=None, timeout=30):
        self.i += 1
        self.ws.send(json.dumps({"id": self.i, "method": method, "params": params or {}}))
        self.ws.settimeout(timeout)
        while True:
            msg = json.loads(self.ws.recv())
            if msg.get("id") == self.i:
                if "error" in msg:
                    raise RuntimeError(msg["error"].get("message"))
                return msg.get("result", {})

    def ev(self, expr):
        r = self.rpc("Runtime.evaluate", {"expression": expr, "returnByValue": True, "awaitPromise": True})
        return (r.get("result") or {}).get("value")


def account_line(user):
    for name in ("bypass_result.txt", "globalized_api.txt", "created.txt"):
        p = HERE / name
        if not p.exists():
            continue
        for line in p.read_text(encoding="utf-8", errors="replace").splitlines():
            parts = line.strip().split(":", 2)
            if len(parts) == 3 and parts[0].lower() == user.lower():
                return parts
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--user", required=True)
    ap.add_argument("--place", default="920587237")
    ap.add_argument("--port", type=int, default=9231)
    ap.add_argument("--proxy", default="")
    args = ap.parse_args()

    acct = account_line(args.user)
    if not acct:
        raise SystemExit(f"account {args.user} not found in local files")
    user, pwd, cookie = acct

    proxy = args.proxy
    if not proxy:
        try:
            import proxy_config
            proxy = proxy_config.url()
        except Exception:
            proxy = ""
    print(f"account={user} proxy={'set' if proxy else 'DIRECT'}")

    profile = pathlib.Path(os.environ.get("TEMP", ".")) / f"wv2_join_{int(time.time())}"
    profile.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ, WV2_PROFILE=str(profile), WV2_PORT=str(args.port),
               WV2_PROXY=proxy, PYTHONNET_RUNTIME="netfx")
    host = subprocess.Popen([PY, "-u", "webview2_host.py"], cwd=str(HERE), env=env,
                            stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT)
    try:
        for _ in range(90):
            time.sleep(1)
            if cdp_alive(args.port):
                break
        else:
            raise SystemExit("host did not boot")
        c = CDP(args.port)
        c.rpc("Network.enable")
        c.rpc("Network.setCookie", {"name": ".ROBLOSECURITY", "value": cookie,
                                    "domain": ".roblox.com", "path": "/",
                                    "secure": True, "httpOnly": True})
        c.rpc("Page.enable")
        url = f"https://www.roblox.com/games/{args.place}/"
        c.rpc("Page.navigate", {"url": url})
        print("navigated", url)

        for sec in range(40):
            time.sleep(1)
            ready = c.ev("document.readyState")
            if ready == "complete" and c.ev("!!document.querySelector('button[data-testid=\"play-button\"], .game-play-btn, #game-details-play-button-container button')"):
                break
        else:
            print("play button not found; title=", c.ev("document.title"))
            return

        logged = c.ev("(async () => { try { const r = await fetch('/my/account', {credentials:'include'}); return r.status; } catch(e) { return -1; } })()")
        print("account endpoint:", logged)

        click = c.ev("(() => { const b = document.querySelector('button[data-testid=\"play-button\"], .game-play-btn, #game-details-play-button-container button'); if(!b) return 'no-btn'; b.click(); return b.innerText.trim(); })()")
        print("clicked:", click)

        for sec in range(20):
            time.sleep(1)
            cap = c.ev("""(() => {
              const ifr = [...document.querySelectorAll('iframe')].find(f => (f.src||'').includes('arkoselabs') || (f.id||'').startsWith('arkose'));
              const cont = document.querySelector('[id^="arkose"], [data-testid="captcha"], .captcha-container');
              if (!ifr && !cont) return null;
              let pk = '', blob = '';
              if (ifr) {
                const m = (ifr.src||'').match(/[?&]pk=([^&]+)/); pk = m ? decodeURIComponent(m[1]) : '';
                const b = (ifr.src||'').match(/[?&]r=([^&]+)/) || (ifr.src||'').match(/[?&]data=([^&]+)/);
                blob = b ? decodeURIComponent(b[1]) : '';
              }
              return {pk: pk, blob_len: blob.length, blob_head: blob.slice(0,60), id: (ifr && ifr.id) || (cont && cont.id) || ''};
            })()""")
            if cap:
                print("CAPTCHA:", json.dumps(cap)[:300])
                return
            launched = c.ev("document.body.innerText.includes('Launching') || location.href.startsWith('roblox-player')")
            if launched:
                print("launch detected (no captcha)")
                return
        print("no captcha and no launch within 20s; title=", c.ev("document.title"))
        print("body:", (c.ev("document.body.innerText.slice(0,200)") or "").replace("\n", " "))
    finally:
        try:
            host.terminate()
        except Exception:
            pass


if __name__ == "__main__":
    main()
