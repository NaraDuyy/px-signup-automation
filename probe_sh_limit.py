"""Probe solvehub's live concurrency: fire 6 creates at once, count 202 vs 429."""
import concurrent.futures as cf
import pathlib
import subprocess
import time
import uuid

import requests

KEY = ""
for line in pathlib.Path(".env").read_text(encoding="utf-8").splitlines():
    if line.startswith("SOLVEHUB_KEY="):
        KEY = line.split("=", 1)[1].strip()
print("key loaded:", bool(KEY))
BASE = "https://www.tiam.codes"
APP = "PXbf8PROpW"
URL = "https://www.roblox.com/createaccount"

SSH = ["ssh", "-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=no",
       "-o", "UserKnownHostsFile=/dev/null", "-o", "ConnectTimeout=15",
       "-i", str(pathlib.Path.home() / ".ssh" / "win10new_ed25519")]
r = subprocess.run(SSH + ["Duy@192.168.184.141", "Get-Content C:\\px-signup\\proxy.txt"],
                   capture_output=True, text=True)
exits = [l.strip() for l in (r.stdout or "").replace("\r", "").splitlines() if l.strip()]
print("exits available:", len(exits))

S = requests.Session()
S.trust_env = False


def parse(line):
    user, port = line.rsplit(":", 1)
    u = user.split("://")[-1]
    login, _, pw = u.partition(":")
    host = login.split("-country-")[0] if "-country-" in login else login
    # Nettify user is the whole credential user; host is the gateway
    return {"login": login, "password": pw, "port": str(port)}


def create(i, line):
    p = parse(line)
    task = {"websiteURL": URL, "websiteKey": APP, "proxyType": "http",
            "proxyAddress": "eu.nettify.xyz", "proxyPort": p["port"],
            "proxyLogin": p["login"], "proxyPassword": p["password"]}
    t0 = time.time()
    try:
        r = S.post(f"{BASE}/v1/tasks",
                   headers={"Authorization": f"Bearer {KEY}",
                            "Content-Type": "application/json",
                            "Idempotency-Key": uuid.uuid4().hex},
                   json={"type": "perimeterx", "task": task}, timeout=40)
        return i, r.status_code, r.text[:90], time.time() - t0
    except Exception as e:
        return i, "ERR", type(e).__name__, time.time() - t0


with cf.ThreadPoolExecutor(max_workers=6) as ex:
    futs = [ex.submit(create, i, line) for i, line in enumerate(exits[:6], 1)]
    res = [f.result() for f in cf.as_completed(futs)]

for i, code, body, secs in sorted(res):
    print(f"  task{i}: HTTP {code} {secs:4.1f}s {body}")

ok = sum(1 for _, c, _, _ in res if c == 202)
print(f"SUMMARY accepted={ok}/6")
