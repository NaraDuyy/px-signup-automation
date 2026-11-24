"""How many requests do we actually send ZeroFarm per hour?

Reads `zf_calls.jsonl` (written by zerofarm_bridge._meter, one line per API
call) on every host and reports measured counts — no schedule arithmetic.

    python zf_rate.py            # last 60 minutes
    python zf_rate.py 180        # last 3 hours
"""
import json
import subprocess
import sys
import time

KEY = "C:/Users/ADMIN/.ssh/win10new_ed25519"
HOSTS = ["win10-new"] + [f"Duy@192.168.184.{137 + i}" for i in range(1, 11)]

REMOTE = r"""
import json, time, collections, pathlib
p = pathlib.Path('C:/px-signup/zf_calls.jsonl')
window = WINDOW
now = time.time()
rows = []
if p.exists():
    for line in p.read_text(encoding='utf-8', errors='replace').splitlines():
        try:
            d = json.loads(line)
        except Exception:
            continue
        if now - d.get('ts', 0) <= window:
            rows.append(d)
c = collections.Counter(r.get('p') for r in rows)
bad = sum(1 for r in rows if str(r.get('c')) not in ('200', '201'))
print(json.dumps({'n': len(rows), 'paths': dict(c), 'errors': bad}))
"""


def probe(host, window):
    code = REMOTE.replace("WINDOW", str(window))
    try:
        r = subprocess.run(
            ["ssh", "-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=no",
             "-o", "UserKnownHostsFile=/dev/null", "-o", "ConnectTimeout=10",
             "-i", KEY, host,
             f'& "C:\\Program Files\\Python313\\python.exe" -c "{code}"'],
            capture_output=True, text=True, timeout=120)
        out = (r.stdout or "").strip().splitlines()
        for line in reversed(out):
            line = line.strip()
            if line.startswith("{"):
                return json.loads(line)
    except Exception as e:
        return {"error": type(e).__name__}
    return {"error": "no-output"}


def main():
    window = int(sys.argv[1]) * 60 if len(sys.argv) > 1 else 3600
    total, by_path, errors = 0, {}, 0
    per_host = {}
    for h in HOSTS:
        got = probe(h, window)
        err = got.get("error")
        if err:
            per_host[h] = f"ERR {err}"
            continue
        n = int(got.get("n") or 0)
        per_host[h] = n
        total += n
        errors += int(got.get("errors") or 0)
        paths = got.get("paths")
        if isinstance(paths, dict):
            for p, c in paths.items():
                by_path[str(p)] = by_path.get(str(p), 0) + int(c)
    hours = max(window / 3600, 0.001)
    print(f"measured window: {hours:.1f} h")
    print(f"total requests : {total}  -> {total / hours:.0f}/hour")
    print(f"non-2xx        : {errors}")
    for h, n in per_host.items():
        print(f"  {h:24} {n}")
    print("by path:")
    for p, n in sorted(by_path.items(), key=lambda kv: -kv[1]):
        print(f"  {p:28} {n:6}  ({n / hours:.1f}/h)")


if __name__ == "__main__":
    main()
