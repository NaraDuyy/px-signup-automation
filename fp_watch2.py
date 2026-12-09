"""Newest sessions: what the identity read-back and the loader now report."""
import pathlib

HERE = pathlib.Path(r"C:\px-signup")
logs = sorted(HERE.glob("live_*_drv.log"), key=lambda p: p.stat().st_mtime, reverse=True)[:6]
keys = ("fingerprint installed", "[fp]", "grace", "form rendered", "signup form",
        "refusal", "px_hold", "form did not render")
for p in logs:
    print(f"== {p.name}")
    shown = 0
    for line in p.read_text(encoding="utf-8", errors="replace").splitlines():
        if any(k in line for k in keys):
            print("   " + line.strip()[:160])
            shown += 1
            if shown >= 7:
                break
