"""Print the STRUCTURE of one live proxy line, with every secret masked."""
import re

line = ""
for ln in open(r"C:\px-signup\proxy.txt", encoding="utf-8"):
    if ln.strip():
        line = ln.strip()
        break

m = re.match(r"(?P<scheme>\w+)://(?P<user>[^:]+):(?P<pwd>[^@]+)@(?P<host>[^/]+)", line)
if not m:
    print("unparsed:", re.sub(r":[^:@/]+@", ":***@", line)[:80])
else:
    u = m.group("user")
    parts = u.split("-")
    masked = "-".join(("***" if i == 0 else p) for i, p in enumerate(parts))
    masked = re.sub(r"sess-[0-9a-z]{6,}", "sess-***", masked)
    print("scheme:", m.group("scheme"))
    print("user  :", masked, f"(len={len(u)}, parts={len(parts)})")
    print("host  :", m.group("host"))
    print("pwd_len:", len(m.group("pwd")))
