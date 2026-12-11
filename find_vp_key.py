import os
import re

BASE = r"C:\px-signup"
pat = re.compile(r"(vaultproxies|api[_-]?key|apikey|token|bearer|secret)", re.I)
keylike = re.compile(r"([A-Za-z0-9_\-]{24,})")

print("=== files mentioning vaultproxies / api keys ===")
for root, dirs, files in os.walk(BASE):
    dirs[:] = [d for d in dirs if d.lower() not in ("awdata", "awdata2", "shots", "system-images")]
    for f in files:
        if not f.lower().endswith((".py", ".ps1", ".bat", ".txt", ".env", ".json", ".cfg", ".ini")):
            continue
        p = os.path.join(root, f)
        try:
            if os.path.getsize(p) > 2_000_000:
                continue
            txt = open(p, encoding="utf-8", errors="replace").read()
        except Exception:
            continue
        for i, line in enumerate(txt.splitlines(), 1):
            if "vaultproxies" in line.lower() or re.search(r"api[_-]?key\s*=", line, re.I):
                shown = line.strip()
                if len(shown) > 110:
                    shown = shown[:110] + "..."
                # mask any long token
                shown = re.sub(r"([A-Za-z0-9_\-]{20,})", lambda m: m.group(1)[:4] + "***", shown)
                print("%s:%d: %s" % (os.path.relpath(p, BASE), i, shown))

print("")
print("=== candidate key files ===")
for name in ("vaultproxies_key.txt", "vault_key.txt", "api_key.txt", ".env", "vp_key.txt"):
    p = os.path.join(BASE, name)
    if os.path.exists(p):
        v = open(p, encoding="utf-8", errors="replace").read().strip()
        print("%s exists len=%d looks_like_key=%s" % (name, len(v), bool(keylike.fullmatch(v))))
    else:
        print("%s missing" % name)
