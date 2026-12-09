"""One attempt on the local machine with the proxy disabled: does the refusal
follow our exits, or does it happen from any network?

proxy.txt is moved aside for the duration (the host reads it directly), then
put back. Nothing else on this machine uses it while a rented-host fleet runs.
"""
import os
import pathlib
import shutil
import subprocess
import sys
import time

HERE = pathlib.Path(__file__).resolve().parent
PY = sys.executable
PORT = "9333"
prof = HERE / "_direct_profile"
proxy = HERE / "proxy.txt"
bak = HERE / "proxy.txt.hold"

shutil.rmtree(prof, ignore_errors=True)
prof.mkdir(parents=True, exist_ok=True)
had = proxy.exists()
if had:
    if bak.exists():
        bak.unlink()
    proxy.rename(bak)

host = None
try:
    env = os.environ.copy()
    for k in ("WV2_PROXY", "STEALTH_PROXY"):
        env.pop(k, None)
    env.update({"WV2_PROFILE": str(prof), "WV2_PORT": PORT, "WV2_SEED": "direct1",
                "PX_NO_MINT": "1"})
    host = subprocess.Popen([PY, "-u", "webview2_host.py"], cwd=str(HERE), env=env,
                            stdout=open(HERE / "direct_host.log", "w"),
                            stderr=subprocess.STDOUT)
    import requests

    t0 = time.time()
    up = False
    while time.time() - t0 < 40:
        try:
            if requests.get(f"http://127.0.0.1:{PORT}/json/list", timeout=2).status_code == 200:
                up = True
                break
        except Exception:
            pass
        time.sleep(0.5)
    print(f"host up: {up} after {time.time()-t0:.1f}s")
    if not up:
        sys.exit(1)

    denv = os.environ.copy()
    denv.pop("WV2_PROXY", None)
    denv["PX_NO_MINT"] = "1"
    denv.update({"WV2_PORT": PORT, "STEALTH_CDP": "1",
                 "STEALTH_SEED": "direct1", "STEALTH_TAG": "direct"})
    with open(HERE / "direct_drv.log", "w") as fh:
        try:
            subprocess.run([PY, "-u", "stealth_driver.py"], cwd=str(HERE), env=denv,
                           stdout=fh, stderr=subprocess.STDOUT, timeout=200)
        except subprocess.TimeoutExpired:
            print("driver hit 200s")
finally:
    if host is not None:
        try:
            host.kill()
        except Exception:
            pass
    if had:
        bak.rename(proxy)

log = (HERE / "direct_drv.log").read_text(encoding="utf-8", errors="replace")
keep = [l for l in log.splitlines()
        if any(k in l.lower() for k in ("refus", "captcha", "px", "created", "saved",
                                        "identity", "error", "answered", "403"))]
print("--- driver verdict ---")
for l in keep[-14:]:
    print("  " + l[:150])
print("--- last lines ---")
for l in log.splitlines()[-4:]:
    print("  " + l[:150])
