"""Same URL through the same proxy over HTTP/1.1 vs HTTP/2."""
import os
import subprocess

base = os.path.dirname(os.path.abspath(__file__))
rows = [l.strip() for l in open(os.path.join(base, "proxy.txt"), encoding="utf-8", errors="replace") if l.strip()]
line = next(r for r in rows if "coldproxy" in r)
URL = "https://www.roblox.com/createaccount"

for flag in ("--http1.1", "--http2"):
    cmd = ["curl.exe", "-sS", "-o", "NUL", flag, "-x", line,
           "--max-time", "40", "-w", "%{http_code} %{time_total} %{size_download} %{http_version}",
           "-A", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/154.0.0.0 Safari/537.36",
           URL]
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=60)
        out = (p.stdout or "").strip()
        err = (p.stderr or "").strip().splitlines()[-1:] or [""]
        print(f"{flag}: rc={p.returncode} {out} {err[0][:60]}")
    except subprocess.TimeoutExpired:
        print(f"{flag}: TIMEOUT >60s")
