import json, pathlib, urllib.request

base = pathlib.Path(r"C:\Users\ADMIN\Desktop\roblox-account-checker")
ask = (base / "opus_ask8.txt").read_text(encoding="utf-8")
body = json.dumps({
    "model": "opus",
    "effort": "medium",
    "mode": "oneshot",
    "max_tokens": 32000,
    "message": ask,
}).encode("utf-8")

req = urllib.request.Request(
    "http://127.0.0.1:8787/v1/chat",
    data=body,
    headers={"Content-Type": "application/json"},
)
with urllib.request.urlopen(req, timeout=1500) as r:
    raw = r.read().decode("utf-8", "replace")

data = json.loads(raw)
text = data.get("text") or ""
(base / "opus_answer8.md").write_text(text, encoding="utf-8")
(base / "opus_raw8.json").write_text(json.dumps(data, indent=1)[:20000], encoding="utf-8")
print("chars=", len(text), "stop=", data.get("stop_reason"),
      "out_tok=", (data.get("usage") or {}).get("output_tokens"),
      "think_tok=", ((data.get("usage") or {}).get("output_tokens_details") or {}).get("thinking_tokens"))
