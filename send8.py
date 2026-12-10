import json, pathlib, urllib.request

base = pathlib.Path(r"C:\Users\ADMIN\Desktop\roblox-account-checker")
ask = (base / "opus_ask8.txt").read_text(encoding="utf-8")
body = json.dumps({
    "model": "opus",
    "effort": "high",
    "mode": "oneshot",
    "max_tokens": 16000,
    "message": ask,
}).encode("utf-8")

req = urllib.request.Request(
    "http://127.0.0.1:8787/v1/chat",
    data=body,
    headers={"Content-Type": "application/json"},
)
with urllib.request.urlopen(req, timeout=1500) as r:
    raw = r.read().decode("utf-8", "replace")

try:
    data = json.loads(raw)
except Exception:
    data = None

if isinstance(data, dict):
    text = data.get("message") or data.get("text") or data.get("content") or data.get("answer")
    if not text:
        text = "KEYS=" + ",".join(data.keys()) + "\n\n" + json.dumps(data)[:6000]
else:
    text = raw

(base / "opus_answer8.md").write_text(text, encoding="utf-8")
print("chars=", len(text))
