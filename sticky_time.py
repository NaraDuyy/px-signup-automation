"""Does the exit hold across the length of one attempt (~45 s)?"""
import time

import requests

raw = ""
for line in open("proxy.txt", errors="ignore"):
    line = line.strip()
    if line:
        raw = line
        break
px = {"http": raw, "https": raw}

seen = []
for i in range(4):
    try:
        r = requests.get("https://api.ipify.org?format=json", proxies=px, timeout=20)
        ip = r.json().get("ip", "?")
    except Exception as e:
        ip = type(e).__name__
    seen.append(ip)
    print(f"t+{i * 45}s: {ip.split('.')[0]}.x.x.x", flush=True)
    if i < 3:
        time.sleep(45)
print("distinct over 135 s:", len(set(seen)))
