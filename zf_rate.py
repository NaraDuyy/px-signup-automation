"""How many requests do we actually send ZeroFarm per hour?

Reads `zf_calls.jsonl` (written by zerofarm_bridge._meter, one line per API
call) and reports measured counts -- no schedule arithmetic.

    python zf_rate.py            # local host, last 60 minutes
    python zf_rate.py 180        # local host, last 3 hours
    python zf_rate.py --all      # sweep every host over ssh (legacy fleet)

The fleet is one host now, so local mode is the default: run it on the box that
owns the log. --all is kept for the older multi-host layout; retired hosts
report ERR/timeout, which is expected and no longer meaningful.
"""
import json
import pathlib
import subprocess
import sys
import time

KEY = "C:/Users/ADMIN/.ssh/win10new_ed25519"
HOSTS = ["win10-new"] + [f"Duy@192.168.184.{137 + i}" for i in range(1, 11)]
LOG = "zf_calls.jsonl"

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
defer = sum(1 for r in rows if r.get('c') == 'DEFERRED')
print(json.dumps({'n': len(rows), 'paths': dict(c), 'errors': bad,
                  'deferred': defer}))
"""


def summarise(rows, window):
    hours = max(window / 3600, 0.001)
    paths, errs, defer = {}, 0, 0
    for r in rows:
        paths[str(r.get("p"))] = paths.get(str(r.get("p")), 0) + 1
        if str(r.get("c")) not in ("200", "201"):
            errs += 1
        if r.get("c") == "DEFERRED":
            defer += 1
    return len(rows), paths, errs, defer, hours


def show(n, paths, errs, defer, hours):
    print(f"measured window: {hours:.1f} h")
    print(f"total requests : {n}  -> {n / hours:.0f}/hour")
    print(f"non-2xx        : {errs}   deferred: {defer}")
    for p, c in sorted(paths.items(), key=lambda kv: -kv[1]):
        print(f"  {p:28} {c:6}  ({c / hours:.1f}/h)")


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
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    window = int(args[0]) * 60 if args else 3600

    if "--all" in sys.argv:
        rows, per_host = [], {}
        for h in HOSTS:
            got = probe(h, window)
            err = got.get("error")
            if err:
                per_host[h] = f"ERR {err}"
                continue
            per_host[h] = int(got.get("n") or 0)
            paths = got.get("paths")
            if isinstance(paths, dict):
                for p, c in paths.items():
                    for _ in range(int(c)):
                        rows.append({"p": p, "c": "200"})
        n, paths, errs, defer, hours = summarise(rows, window)
        show(n, paths, errs, defer, hours)
        for h, v in per_host.items():
            print(f"  {h:24} {v}")
        return

    p = pathlib.Path(LOG)
    if not p.exists():
        print(f"no {LOG} here -- run this on the host that owns the log, "
              f"or pass --all")
        return
    now = time.time()
    rows = []
    for line in p.read_text(encoding="utf-8", errors="replace").splitlines():
        try:
            d = json.loads(line)
        except Exception:
            continue
        if now - float(d.get("ts") or 0) <= window:
            rows.append(d)
    show(*summarise(rows, window))


if __name__ == "__main__":
    main()
