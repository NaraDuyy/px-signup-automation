"""Show proxy line structure with key material masked."""
import os
import re

base = os.path.dirname(os.path.abspath(__file__))
rows = [l.strip() for l in open(os.path.join(base, "proxy.txt"), encoding="utf-8", errors="replace") if l.strip()]

def mask(tok):
    if len(tok) >= 18:
        return f"[REDACTED len={len(tok)}]"
    return tok

for tag, key in (("vaultproxies", "vaultproxies"), ("coldproxy", "coldproxy")):
    line = next((r for r in rows if key in r), None)
    if not line:
        print(f"{tag}: none")
        continue
    m = re.match(r"(\w+)://([^@]+)@([^:/]+):(\d+)", line)
    if not m:
        mm = re.search(r"@([^:/]+):(\d+)", line)
        print(f"{tag}: scheme=? host={mm.group(1) if mm else '?'} port={mm.group(2) if mm else '?'}")
        continue
    scheme, userinfo, host, port = m.groups()
    parts = userinfo.split(":")
    user = parts[0]
    rest = parts[1:]
    toks = user.split("-")
    print(f"{tag}: scheme={scheme} host={host} port={port}")
    print(f"  user tokens ({len(toks)}): " + " | ".join(mask(t) for t in toks))
    print(f"  secret fields: {len(rest)} -> " + " | ".join(f"len={len(x)}" for x in rest))
