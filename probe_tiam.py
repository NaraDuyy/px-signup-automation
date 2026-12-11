import os
import re

base = r"C:\px-signup"
hits = []
for name in os.listdir(base):
    low = name.lower()
    if not low.endswith((".py", ".ps1", ".bat", ".vbs", ".cmd", ".txt", ".json")):
        continue
    if "tiam" in low or "halva" in low or "px_" in low:
        hits.append(name)
print("tiam/halva files:", hits[:30])

print("---- env keys ----")
for envname in (".env", "px_keys.txt", "keys.txt", "api_keys.txt"):
    p = os.path.join(base, envname)
    if os.path.exists(p):
        for line in open(p, encoding="utf-8", errors="replace").read().splitlines():
            if "=" in line and not line.strip().startswith("#"):
                k, v = line.split("=", 1)
                print(envname, k.strip(), "= [len %d]" % len(v.strip()))

print("---- tiam script headers ----")
for name in hits:
    if not name.endswith(".py"):
        continue
    p = os.path.join(base, name)
    try:
        t = open(p, encoding="utf-8", errors="replace").read()
    except Exception:
        continue
    low = t.lower()
    if "tiam" in low:
        urls = re.findall(r"https?://[^\s'\"]+", t)[:4]
        print(name, "urls=", urls)
