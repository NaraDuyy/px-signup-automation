"""Measure a WebView2 host tree's RSS under memory-lean flags.

Baseline from production: 506-799 MB per host tree (mean ~610 MB).
Linux/Xvfb comparison: ~220 MB per window.
"""
import json
import os
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
PY = sys.executable
PORT = int(os.environ.get("WV2_PORT", "9299"))
PROFILE = os.environ.get("WV2_PROFILE", HERE + r"\wv2_memtest")
EXTRA = os.environ.get("WV2_EXTRA_ARGS", "")

env = dict(os.environ)
env.update({"WV2_PORT": str(PORT), "WV2_PROFILE": PROFILE})
if EXTRA:
    env["WV2_EXTRA_ARGS"] = EXTRA

import requests  # noqa: E402

print("flags:", EXTRA or "(none)", flush=True)
host = subprocess.Popen([PY, "-u", "webview2_host.py"], cwd=HERE, env=env,
                        stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT,
                        creationflags=subprocess.CREATE_NEW_PROCESS_GROUP)
ready = False
for _ in range(60):
    time.sleep(1)
    try:
        if requests.get("http://127.0.0.1:%d/json/version" % PORT, timeout=2).ok:
            ready = True
            break
    except Exception:
        pass
print("ready:", ready, flush=True)
if not ready:
    host.kill()
    raise SystemExit(1)

PS = (
    "$all = Get-CimInstance Win32_Process; "
    "$tree = @($all | Where-Object { $_.ProcessId -eq %d }); "
    "$frontier = @(%d); "
    "for ($i=0; $i -lt 3; $i++) { "
    "  $kids = $all | Where-Object { $frontier -contains $_.ParentProcessId }; "
    "  if (-not $kids) { break }; "
    "  $tree += $kids; $frontier = $kids.ProcessId }; "
    "\"procs=\" + $tree.Count + \" rss_MB=\" + [math]::Round((($tree | "
    "Measure-Object WorkingSetSize -Sum).Sum)/1MB)"
) % (host.pid, host.pid)

for label, wait in (("at_ready", 5), ("after_60s", 60)):
    time.sleep(wait)
    r = subprocess.run(["powershell", "-NoProfile", "-Command", PS],
                       capture_output=True, text=True, timeout=60)
    print(label, (r.stdout or "").strip(), flush=True)

host.kill()
print("done", flush=True)
