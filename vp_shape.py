import re

rows = [l.strip() for l in open(r"C:\px-signup\proxy_vault.txt", encoding="utf-8", errors="replace") if l.strip()]
seen = set()
for r in rows:
    m = re.match(r"http://([^:]+):([^@]+)@([^:]+):(\d+)", r)
    if not m:
        continue
    user, pwd, host, port = m.groups()
    shape = re.sub(r"-(sess|session)-[a-z0-9]+", r"-\1-<ID>", user)
    shape = re.sub(r"-\d{8,}", "-<NUM>", shape)
    key = (shape, host, port, len(pwd))
    if key in seen:
        continue
    seen.add(key)
    print(f"user_shape={shape} host={host} port={port} pwdlen={len(pwd)}")
    if len(seen) >= 6:
        break
print("distinct user prefixes:", len({r.split("//")[1].split("-")[0] for r in rows}))
