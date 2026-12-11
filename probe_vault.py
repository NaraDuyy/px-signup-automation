import os
import re

base = r"C:\px-signup"
p = os.path.join(base, "proxy_vault.txt")
rows = [l.strip() for l in open(p, encoding="utf-8", errors="replace") if l.strip()]
print("vault rows:", len(rows))
s = rows[0]
s = re.sub(r"^([^:@/]+):([^@/]+)@", "[REDACTED]@", s)
s = re.sub(r"//[^@/]+@", "//[REDACTED]@", s)
print("shape:", s)
hosts = {}
for r in rows[:40]:
    m = re.search(r"@([^:/@]+)", r)
    if m:
        hosts[m.group(1)] = hosts.get(m.group(1), 0) + 1
print("hosts(first 40):", list(hosts.items())[:6])

print("---- scripts mentioning vaultproxies/refill ----")
for name in os.listdir(base):
    if not name.lower().endswith((".py", ".ps1", ".bat", ".vbs", ".cmd")):
        continue
    fp = os.path.join(base, name)
    try:
        t = open(fp, encoding="utf-8", errors="replace").read()
    except Exception:
        continue
    low = t.lower()
    if "vaultproxies" in low or "refill" in low or "vault" in low:
        print(name, os.path.getsize(fp))

print("---- .env keys ----")
envp = os.path.join(base, ".env")
if os.path.exists(envp):
    for line in open(envp, encoding="utf-8", errors="replace").read().splitlines():
        if "=" in line and not line.strip().startswith("#"):
            k, v = line.split("=", 1)
            print(k.strip(), "=", ("[SET len=%d]" % len(v.strip())) if v.strip() else "[EMPTY]")
