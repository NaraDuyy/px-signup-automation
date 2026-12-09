"""Scan every live window's visible text for signup errors; report counts."""
import json
import re

import requests
from websocket import create_connection

EXPR = "(() => document.body ? document.body.innerText.replace(/\\s+/g,' ') : '')()"
PATTERNS = {
    "pwd_match_user": r"shouldn't match username",
    "pwd_simple": r"too simple|Is not a simple password",
    "name_taken": r"already taken|Username not appropriate|not allowed",
    "rate": r"Too many|try again later|slow down",
    "birthday": r"Birthday",
    "add_password": r"Add password",
    "signup_btn": r"Sign Up",
    "wizard_hi": r"Create account Hi ",
}
counts = {k: 0 for k in PATTERNS}
seen = 0
samples = {}
for port in range(9240, 9290):
    try:
        lst = requests.get(f"http://127.0.0.1:{port}/json/list", timeout=2).json()
    except Exception:
        continue
    pages = [t for t in lst if t.get("type") == "page"]
    if not pages:
        continue
    try:
        c = create_connection(pages[0]["webSocketDebuggerUrl"], timeout=5)
        c.send(json.dumps({"id": 1, "method": "Runtime.evaluate",
                           "params": {"expression": EXPR, "returnByValue": True}}))
        txt = ""
        while True:
            m = json.loads(c.recv())
            if m.get("id") == 1:
                txt = m["result"]["result"].get("value") or ""
                break
        c.close()
    except Exception:
        continue
    seen += 1
    for k, p in PATTERNS.items():
        if re.search(p, txt, re.I):
            counts[k] += 1
            if k not in samples:
                samples[k] = (port, txt[:200])
print("windows scanned:", seen)
for k, v in counts.items():
    print(f"  {k:16s} {v}")
for k, (port, s) in samples.items():
    print(f"  e.g. {k} @{port}: {s[:150]}")
