"""A/B: same Windows box, same driver, same proxies -- but Edge forced onto a
software rasterizer (SwiftShader) via --use-angle=swiftshader.

Production uses hardware ANGLE/D3D11 and passes ~50%. If this collapses to 0
the GPU implementation is the gate; if it holds near 50% the GPU is a red
herring and fonts/timing are what differ on Linux.
"""
import json
import os
import pathlib
import random
import re
import subprocess
import sys
import time

import requests

HERE = pathlib.Path(r"C:\px-signup")
PY = r"C:\Program Files\Python313\python.exe"
EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
ATTEMPTS = int(os.environ.get("SW_ATTEMPTS", "5"))
BASE_PORT = 9290
EXTRA = os.environ.get("SW_EXTRA", "--use-angle=swiftshader --enable-unsafe-swiftshader")

proxies = [l.strip() for l in (HERE / "proxy.txt").read_text().splitlines()
           if l.strip() and not l.startswith("#")]


def cdp_alive(port):
    try:
        return requests.get("http://127.0.0.1:%d/json/version" % port, timeout=2).ok
    except Exception:
        return False


def gl_renderer(port):
    try:
        import websocket
        lst = requests.get("http://127.0.0.1:%d/json/list" % port, timeout=4).json()
        pg = next(x for x in lst if x.get("type") == "page")
        ws = websocket.create_connection(pg["webSocketDebuggerUrl"], timeout=10)
        js = ("(() => { const c = document.createElement('canvas').getContext('webgl');"
              " if (!c) return 'no-ctx'; const d = c.getExtension('WEBGL_debug_renderer_info');"
              " return d ? c.getParameter(d.UNMASKED_RENDERER_WEBGL) : 'no-ext'; })()")
        ws.send(json.dumps({"id": 1, "method": "Runtime.evaluate",
                            "params": {"expression": js, "returnByValue": True}}))
        while True:
            m = json.loads(ws.recv())
            if m.get("id") == 1:
                ws.close()
                return m.get("result", {}).get("result", {}).get("value")
    except Exception as e:
        return "probe-err:" + type(e).__name__


results = []
for i in range(ATTEMPTS):
    port = BASE_PORT + i
    raw = proxies[i % len(proxies)]
    # the gateway authenticates by source IP; inline user:pass in
    # --proxy-server is not supported by Chromium, so keep host:port only
    from urllib.parse import urlsplit
    u = urlsplit(raw if "://" in raw else "http://" + raw)
    proxy = u.netloc.split("@")[-1]
    if not proxy and u.hostname:
        proxy = "%s:%d" % (u.hostname, u.port or 10808)
    prof = HERE / ("edge_sw_%d" % i)
    args = [EDGE, "--remote-debugging-port=%d" % port,
            "--remote-allow-origins=*",
            "--user-data-dir=%s" % prof,
            "--proxy-server=%s" % (os.environ.get("SW_LOCAL_PROXY") or ("http://" + proxy)),
            "--no-first-run", "--no-default-browser-check",
            "--window-size=1280,900", "--window-position=0,0"]
    args += EXTRA.split()
    args.append("about:blank")
    kind = "host_gone"
    edge = None
    try:
        edge = subprocess.Popen(args, stdout=subprocess.DEVNULL,
                                stderr=subprocess.DEVNULL,
                                creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
        for _ in range(45):
            time.sleep(1)
            if cdp_alive(port):
                break
        else:
            raise RuntimeError("no cdp")
        print("[%d] renderer=%s" % (i, str(gl_renderer(port))[:70]), flush=True)
        denv = dict(os.environ)
        denv.update({"WV2_PORT": str(port),
                     "WV2_PROXY": os.environ.get("SW_LOCAL_PROXY") or proxy,
                     "STEALTH_CDP": "1", "STEALTH_SEED": str(random.randint(1, 10**9)),
                     "PX_NO_MINT": "1"})
        with open(HERE / ("edge_sw_%d_drv.log" % i), "w") as fh:
            subprocess.run([PY, "-u", "stealth_driver.py"], cwd=str(HERE),
                           stdout=fh, stderr=subprocess.STDOUT, timeout=900, env=denv)
        txt = (HERE / ("edge_sw_%d_drv.log" % i)).read_text(encoding="utf-8", errors="replace")
        if "to created.txt" in txt:
            kind = "created"
        elif "refusal" in txt:
            kind = "refused"
        elif "no answer" in txt:
            kind = "no_answer"
        else:
            kind = "other"
        m = re.search(r"saved (\S+) to created\.txt", txt)
        print("[%d] %s %s" % (i, kind, m.group(1) if m else ""), flush=True)
    except Exception as e:
        print("[%d] error %s" % (i, type(e).__name__), flush=True)
    finally:
        results.append(kind)
        if edge is not None:
            try:
                subprocess.run(["taskkill", "/F", "/T", "/PID", str(edge.pid)],
                               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            except Exception:
                pass
        time.sleep(2)

print("=== EDGE SWIFTSHADER: %d/%d created (%s) ==="
      % (results.count("created"), ATTEMPTS, ",".join(results)))
