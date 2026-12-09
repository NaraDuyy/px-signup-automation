"""Run the driver with a timestamp on every line, and watch the page URL change."""
import subprocess
import sys
import threading
import time

import requests

T0 = time.time()
STOP = False


def watch():
    last = None
    while not STOP:
        try:
            tabs = requests.get("http://127.0.0.1:9999/json/list", timeout=1).json()
            page = next((t for t in tabs if t.get("type") == "page"), None)
            cur = (page or {}).get("url", "?")[:45]
        except Exception:
            cur = "<no cdp>"
        if cur != last:
            print(f"{time.time()-T0:6.1f}s [page] {cur}", flush=True)
            last = cur
        time.sleep(0.7)


th = threading.Thread(target=watch, daemon=True)
th.start()
p = subprocess.Popen([sys.executable, "-u", "stealth_driver.py"],
                     stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
for line in p.stdout:
    print(f"{time.time()-T0:6.1f}s {line.rstrip()}", flush=True)
p.wait()
STOP = True
