"""What the newest sessions logged about identity, reopen and refusals."""
import pathlib

HERE = pathlib.Path(r"C:\px-signup")
logs = sorted(HERE.glob("live_*_drv.log"), key=lambda p: p.stat().st_mtime, reverse=True)[:6]
keys = ("fingerprint installed", "[fp]", "reopen:", "refusal", "form did not", "pre-nav failed")
for p in logs:
    print(f"== {p.name}")
    shown = 0
    for line in p.read_text(encoding="utf-8", errors="replace").splitlines():
        if any(k in line for k in keys):
            print("   " + line.strip()[:150])
            shown += 1
            if shown >= 6:
                break
