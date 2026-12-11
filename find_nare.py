"""Find any stored line for the narernmnw1 account; print file, and password length only."""
import os
import re

TARGET = "narernmnw1"
ROOTS = [r"C:\px-signup", r"C:\Users\ADMIN\Desktop", r"C:\Users\ADMIN\Documents"]
found = []
for root in ROOTS:
    for dirpath, dirs, files in os.walk(root):
        dirs[:] = [d for d in dirs if d.lower() not in (
            "appdata", "node_modules", ".git", "awdata", "system-images", "windows")]
        if dirpath[len(root):].count(os.sep) > 3:
            dirs[:] = []
            continue
        for f in files:
            p = os.path.join(dirpath, f)
            try:
                if os.path.getsize(p) > 5_000_000:
                    continue
                t = open(p, encoding="utf-8", errors="replace").read()
            except Exception:
                continue
            if TARGET in t:
                for i, ln in enumerate(t.splitlines(), 1):
                    if TARGET not in ln:
                        continue
                    m = re.search(r"([^:/@\s]+):([^@\s]+)@", ln)
                    if m:
                        user, pw = m.group(1), m.group(2)
                        shown = "%s : <pw len=%d>" % (user, len(pw))
                    else:
                        shown = re.sub(r"[A-Za-z0-9_\-]{12,}", lambda x: x.group(0)[:4] + "***", ln.strip())
                    found.append("%s:%d  %s" % (os.path.relpath(p, root), i, shown[:150]))
print("hits=%d" % len(found))
for h in found[:30]:
    print(h)
