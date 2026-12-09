"""Which driver logs never reached the fingerprint step, and how far did they get?"""
import pathlib

HERE = pathlib.Path(r"C:\px-signup")
logs = sorted(HERE.glob("live_*_drv.log"), key=lambda p: p.stat().st_mtime, reverse=True)[:40]
applied = failed = reopen = 0
missing = []
for p in logs:
    t = p.read_text(encoding="utf-8", errors="replace")
    has_a = "per-window fingerprint applied" in t
    applied += has_a
    failed += "fingerprint failed" in t
    reopen += "reopen:" in t
    if not has_a:
        head = " | ".join([l.strip() for l in t.splitlines()[:3] if l.strip()])[:140]
        missing.append((p.name, len(t.splitlines()), head))

print(f"logs={len(logs)} applied={applied} failed={failed} reopen={reopen} missing={len(missing)}")
for name, n, head in missing:
    print(f"  {name} lines={n} :: {head}")
