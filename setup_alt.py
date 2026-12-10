"""Put the supplied proxies in place for a timed A/B, without printing them."""
import os
import shutil

src = "_alt_proxies.txt"
raw = [l.strip() for l in open(src, errors="ignore") if l.strip() and l.count(":") >= 3]

out = []
for l in raw:
    if "://" in l:
        out.append(l)
        continue
    h, p, u, pw = l.split(":")[:4]
    out.append(f"http://{u}:{pw}@{h}:{p}")

if not os.path.exists("proxy_main_backup.txt"):
    shutil.copyfile("proxy.txt", "proxy_main_backup.txt")
    print("backed up proxy.txt -> proxy_main_backup.txt")

open("proxy.txt", "w", encoding="utf-8", newline="\n").write("\n".join(out) + "\n")
print("proxy.txt lines", len(out))

bat = open("cdp_loop.bat", errors="ignore").read()
lines = []
for line in bat.splitlines():
    low = line.strip().lower()
    if low.startswith("set pool_provider="):
        lines.append("set POOL_PROVIDER=")
    elif low.startswith("set residential_only="):
        lines.append("set RESIDENTIAL_ONLY=0")
    else:
        lines.append(line)
open("cdp_loop_alt.bat", "w", encoding="utf-8", newline="\r\n").write("\r\n".join(lines) + "\r\n")
print("cdp_loop_alt.bat written")
