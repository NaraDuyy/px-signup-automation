import os
import re

ROOTS = [r"C:\px-signup", r"C:\Users\ADMIN\Desktop", r"C:\Users\ADMIN\Documents", r"C:\Users\ADMIN"]
pat = re.compile(r"(VP_[A-Za-z0-9_\-]{8,})")
hits = []
seen = set()
for root in ROOTS:
    if not os.path.isdir(root):
        continue
    for dirpath, dirs, files in os.walk(root):
        dirs[:] = [d for d in dirs if d.lower() not in (
            "appdata", "node_modules", ".git", "awdata", "system-images", "windows", "program files")]
        depth = dirpath[len(root):].count(os.sep)
        if depth > 3:
            dirs[:] = []
            continue
        for f in files:
            if f.lower().endswith((".txt", ".env", ".json", ".py", ".ps1", ".bat", ".cfg", ".ini", ".yaml", ".yml", ".md")):
                p = os.path.join(dirpath, f)
                try:
                    if os.path.getsize(p) > 3_000_000:
                        continue
                    t = open(p, encoding="utf-8", errors="replace").read()
                except Exception:
                    continue
                for m in pat.finditer(t):
                    k = m.group(1)
                    if k in seen:
                        continue
                    seen.add(k)
                    hits.append((p, k[:7] + "***" + "len=%d" % len(k)))
print("candidates=%d" % len(hits))
for p, k in hits[:20]:
    print(p, k)
