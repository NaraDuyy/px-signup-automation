"""How often the first (un-injected) document is actually replaced, plus reopen use."""
import pathlib

HERE = pathlib.Path(r"C:\px-signup")
logs = sorted(HERE.glob("live_*_drv.log"), key=lambda p: p.stat().st_mtime, reverse=True)[:40]
c = {"logs": len(logs), "applied": 0, "still_loading": 0, "reload": 0,
     "reopen": 0, "created": 0, "refused": 0}
for p in logs:
    t = p.read_text(encoding="utf-8", errors="replace")
    c["applied"] += "per-window fingerprint applied" in t
    c["still_loading"] += "still loading at t+" in t
    c["reload"] += " -> reload" in t or "reload:" in t
    c["reopen"] += "reopen:" in t
    c["created"] += "saved " in t
    c["refused"] += "refused_403" in t
print(" ".join(f"{k}={v}" for k, v in c.items()))
