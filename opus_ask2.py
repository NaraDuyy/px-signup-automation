"""Send a sanitised prompt to the local gateway and save the answer."""
import json
import urllib.request

prompt = open("opus_ask2.txt", encoding="utf-8").read()
body = json.dumps({
    "model": "opus",
    "effort": "high",
    "mode": "oneshot",
    "max_tokens": 4000,
    "message": prompt,
}).encode()
req = urllib.request.Request("http://127.0.0.1:8787/v1/chat", data=body,
                             headers={"Content-Type": "application/json"})
with urllib.request.urlopen(req, timeout=600) as r:
    data = json.loads(r.read().decode())
text = data.get("text") or data.get("content") or json.dumps(data)
open("opus_answer2.md", "w", encoding="utf-8").write(text)
print("chars:", len(text))
print(text[:600])
