"""Print provider + md5 of each proxy line (no credentials exposed)."""
import hashlib
import os

base = os.path.dirname(os.path.abspath(__file__))
rows = [l.strip() for l in open(os.path.join(base, "proxy.txt"), encoding="utf-8", errors="replace") if l.strip()]
for r in rows:
    tag = "cp" if "coldproxy" in r else ("vp" if "vaultproxies" in r else "other")
    print(f"{tag} {hashlib.md5(r.encode()).hexdigest()[:12]}")
