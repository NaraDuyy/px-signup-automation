"""Fleet state after the restart: ports, identity read-back, and what the host opened."""
import pathlib
import socket

HERE = pathlib.Path(r"C:\px-signup")
up = []
for p in range(9240, 9288):
    s = socket.socket()
    s.settimeout(0.2)
    try:
        if s.connect_ex(("127.0.0.1", p)) == 0:
            up.append(p)
    finally:
        s.close()
print(f"ports_up={len(up)}")

for f in sorted(HERE.glob("live_*_drv.log"), key=lambda p: p.stat().st_mtime, reverse=True)[:5]:
    for ln in f.read_text(encoding="utf-8", errors="replace").splitlines():
        if "[fp]" in ln or "fingerprint installed" in ln or "refusal" in ln:
            print(f"  {f.name}: {ln.strip()[:140]}")

for f in sorted(HERE.glob("live_*_host.log"), key=lambda p: p.stat().st_mtime, reverse=True)[:3]:
    txt = f.read_text(encoding="utf-8", errors="replace")
    line = next((l for l in txt.splitlines() if "Navigate(" in l), "(booting)")
    print(f"  {f.name}: {line.strip()[:120]}")
