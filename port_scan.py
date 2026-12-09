"""Is any WebView2 debug port up, and what are the newest hosts saying?"""
import pathlib
import socket

HERE = pathlib.Path(r"C:\px-signup")
open_ports = []
for p in range(9200, 9401):
    s = socket.socket()
    s.settimeout(0.15)
    try:
        if s.connect_ex(("127.0.0.1", p)) == 0:
            open_ports.append(p)
    finally:
        s.close()
print(f"open_ports={len(open_ports)} {open_ports[:40]}")

for pat in ("live_*_host.log", "live_*_drv.log"):
    newest = sorted(HERE.glob(pat), key=lambda p: p.stat().st_mtime, reverse=True)[:2]
    for f in newest:
        lines = f.read_text(encoding="utf-8", errors="replace").splitlines()
        print(f"== {f.name} ({len(lines)} lines)")
        for ln in lines[-6:]:
            print("   " + ln.strip()[:150])

log = HERE / "cdp_live.log"
if log.exists():
    lines = log.read_text(encoding="utf-8", errors="replace").splitlines()
    print("== cdp_live.log tail")
    for ln in lines[-12:]:
        print("   " + ln.strip()[:150])
