"""Dump the solver's FULL response shape (keys, types, lengths - no values).

Answers the question "are we throwing away an artifact?" by showing every field the
task returns, rather than only the cookies our integration happens to parse.
"""
import json
import pathlib
import sys
import time
import uuid

import requests

sys.path.insert(0, r"C:\Users\ADMIN\Desktop\roblox-account-checker")
from px_solver import load_env, key_for, parse_proxy  # noqa: E402

load_env()
KEY = key_for("solvehub")
PROXY = open(r"C:/Users/ADMIN/AppData/Local/hermes/cache/scratch/one_pool.txt",
             encoding="utf-8").read().strip()
p = parse_proxy(PROXY)
URL = "https://www.roblox.com/createaccount"
H = {"Authorization": f"Bearer {KEY}", "Idempotency-Key": uuid.uuid4().hex}

task = {"websiteURL": URL, "websiteKey": "PXbf8PROpW", "proxyType": "http",
        "proxyAddress": p["host"], "proxyPort": str(p["port"])}
if p["login"]:
    task["proxyLogin"] = p["login"]
    task["proxyPassword"] = p["password"]

r = requests.post("https://www.tiam.codes/v1/tasks",
                  json={"type": "perimeterx", "task": task}, headers=H, timeout=60)
print("create:", r.status_code)
d = r.json()
tid = d.get("id") or d.get("taskId") or (d.get("data") or {}).get("id")
print("task_id:", (tid or "")[:12], "create_keys:", sorted(d))

res = {}
for _ in range(90):
    time.sleep(2)
    res = requests.get(f"https://www.tiam.codes/v1/tasks/{tid}", headers=H, timeout=60).json()
    if (res.get("status") or "").lower() in ("completed", "ready", "solved", "success",
                                             "failed", "cancelled", "error"):
        break


def shape(obj, depth=0, prefix=""):
    out = []
    if isinstance(obj, dict):
        for k, v in obj.items():
            if isinstance(v, (dict, list)):
                out.append(f"{prefix}{k}: {type(v).__name__}")
                if depth < 2:
                    out += shape(v, depth + 1, prefix + "  ")
            else:
                s = str(v)
                redacted = ("cookie" in k.lower() or "password" in k.lower()
                            or "login" in k.lower())
                val = f"<{len(s)} chars>" if redacted else (s[:50] + ("..." if len(s) > 50 else ""))
                out.append(f"{prefix}{k}: {val}")
    elif isinstance(obj, list):
        out.append(f"{prefix}[{len(obj)} items]")
    return out


print("status:", res.get("status"))
for line in shape(res):
    print("  " + line)
