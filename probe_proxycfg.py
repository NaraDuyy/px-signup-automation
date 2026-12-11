import os
import re

base = r"C:\px-signup"
for name in ("proxy_vault.txt", "proxy.txt", "nettify.txt", "proxy_main_backup.txt"):
    p = os.path.join(base, name)
    if os.path.exists(p):
        n = sum(1 for l in open(p, encoding="utf-8", errors="replace") if l.strip())
        print(f"{name}: lines={n} bytes={os.path.getsize(p)}")
    else:
        print(f"{name}: MISSING")

print("---- proxy_config.py (masked) ----")
p = os.path.join(base, "proxy_config.py")
if os.path.exists(p):
    txt = open(p, encoding="utf-8", errors="replace").read()
    txt = re.sub(r"([A-Za-z0-9_\-]{24,})", "[TOKEN]", txt)
    print(txt[:2500])

print("---- proxy_up.py (masked, first 60 lines) ----")
p = os.path.join(base, "proxy_up.py")
if os.path.exists(p):
    lines = open(p, encoding="utf-8", errors="replace").read().splitlines()[:60]
    txt = "\n".join(lines)
    txt = re.sub(r"([A-Za-z0-9_\-]{24,})", "[TOKEN]", txt)
    print(txt)
