import json
import pathlib
import time

import requests

msg = pathlib.Path("opus_ask.txt").read_text(encoding="utf-8")
payload = {"model": "opus", "effort": "high", "mode": "oneshot",
           "max_tokens": 4000, "message": msg}
t0 = time.time()
r = requests.post("http://127.0.0.1:8787/v1/chat", json=payload, timeout=600)
print("status:", r.status_code, f"{time.time()-t0:.0f}s")
try:
    j = r.json()
except Exception:
    print(r.text[:400])
    raise SystemExit
for k in ("text", "answer", "content", "response", "message"):
    if k in j and isinstance(j[k], str):
        pathlib.Path("opus_answer.md").write_text(j[k], encoding="utf-8")
        print("saved", len(j[k]), "chars")
        break
else:
    print(json.dumps(j)[:4000])
