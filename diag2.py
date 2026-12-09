"""Why are the windows gone? Runner tail, host tail, process counts."""
import pathlib
import subprocess

HERE = pathlib.Path(r"C:\px-signup")
for name in ("cdp_live.log",):
    f = HERE / name
    if f.exists():
        lines = f.read_text(encoding="utf-8", errors="replace").splitlines()
        print(f"== {name} tail ({len(lines)} lines)")
        for ln in lines[-16:]:
            print("   " + ln.strip()[:150])

newest = sorted(HERE.glob("live_*_host.log"), key=lambda p: p.stat().st_mtime, reverse=True)[:1]
for f in newest:
    print(f"== {f.name} full")
    for ln in f.read_text(encoding="utf-8", errors="replace").splitlines()[-14:]:
        print("   " + ln.strip()[:150])

out = subprocess.run(["powershell", "-NoProfile", "-Command",
                      "@(Get-Process python).Count; @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count"],
                     capture_output=True, text=True, timeout=30)
print("python/msedgewebview2:", out.stdout.replace("\r", " ").strip())
