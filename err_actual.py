"""Print the literal error text behind each bucket, not the bucket name."""
import glob
import os
import re

PATS = [
    ("cdp_dead", r"CDP DEAD[^\n]*"),
    ("cdp_dead_ctx", r"(ConnectionClosed[^\n]*|websocket[^\n]*closed[^\n]*|"
                     r"Connection to remote host was lost[^\n]*|"
                     r"WebSocket connection is closed[^\n]*|"
                     r"Target closed[^\n]*|Runtime\.evaluate[^\n]*error[^\n]*)"),
    ("host_gone", r"(host did not boot[^\n]*|10061[^\n]*|Connection refused[^\n]*|"
                  r"Max retries exceeded[^\n]*|Failed to establish[^\n]*|"
                  r"ERR_CONNECTION[^\n]*|No connection could be made[^\n]*)"),
    ("refusal_http", r"\[sig\] signup answered \d+[^\n]*"),
    ("refusal_dom", r"refusal screen detected:[^\n]*"),
    ("px_hold", r"px hold challenge up[^\n]*"),
    ("swallowed", r"submit swallowed[^\n]*"),
]

files = sorted(glob.glob("live_*_drv.log"), key=os.path.getmtime)[-40:]
files.append("cdp_live.log")

seen = {k: 0 for k, _ in PATS}
for f in files:
    if not os.path.exists(f):
        continue
    txt = open(f, errors="ignore").read()
    for tag, pat in PATS:
        for m in re.finditer(pat, txt):
            if seen[tag] >= 3:
                continue
            line = m.group(0).strip()
            if tag == "host_gone" and len(line) < 12:
                continue
            print(f"[{tag}] {f}: {line[:300]}")
            seen[tag] += 1

print("counts_with_sample:", {k: v for k, v in seen.items()})
