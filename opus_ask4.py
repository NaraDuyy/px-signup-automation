import json
import urllib.request

prompt = open("opus_ask6.txt", encoding="utf-8").read()
body = json.dumps({"model": "opus", "effort": "high", "mode": "oneshot",
                   "max_tokens": 4000, "message": prompt}).encode()
req = urllib.request.Request("http://127.0.0.1:8787/v1/chat", data=body,
                             headers={"Content-Type": "application/json"})
with urllib.request.urlopen(req, timeout=600) as r:
    data = json.loads(r.read().decode())
text = data.get("text") or data.get("content") or json.dumps(data)[:2000]
open("opus_answer6.md", "w", encoding="utf-8").write(text)
print("chars", len(text))
print(text[:600])
