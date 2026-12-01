"""Drain both rental spools, with hard timeouts on every network call.

The PowerShell version wedged: one stalled ssh left the scheduled task in
"Running" and schtasks then refused to start new instances, so the drain
stopped silently while the boxes kept producing. subprocess.run(timeout=...)
actually kills a stuck child, so this cannot hang the task.

Per host: ask the box to zip its spool -> copy the zip -> unpack locally ->
append C|/G| rows to created.txt / bypass_result.txt / bypass_at.jsonl ->
delete the zip on the box.
"""
import json
import os
import shutil
import subprocess
import sys

CREATE_NO_WINDOW = 0x08000000
import sys
import tempfile
import time
import zipfile

REPO = os.path.dirname(os.path.abspath(__file__))
KEY = r"C:\Users\ADMIN\.ssh\dedicated_ed25519"
SSH = r"C:\Windows\System32\OpenSSH\ssh.exe"
SCP = r"C:\Windows\System32\OpenSSH\scp.exe"
OPTS = ["-q", "-o", "StrictHostKeyChecking=no", "-o", "UserKnownHostsFile=NUL",
        "-o", "ConnectTimeout=15", "-o", "ServerAliveInterval=10",
        "-o", "ServerAliveCountMax=2", "-o", "ConnectionAttempts=2", "-i", KEY]
HOSTS = ["100.78.45.10", "100.115.116.16"]
LOG = os.path.join(REPO, "rental_sync.log")


def say(msg):
    """print() only when a console exists (pythonw sets sys.stdout to None)."""
    try:
        if sys.stdout:
            print(msg, flush=True)
    except Exception:
        pass


def log(msg):
    with open(LOG, "a", encoding="utf-8") as fh:
        fh.write(f"{time.strftime('%Y-%m-%d %H:%M:%S')} {msg}\n")


def run(cmd, timeout):
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout,
                           stdin=subprocess.DEVNULL, creationflags=CREATE_NO_WINDOW)
        return r.returncode, (r.stdout or "") + (r.stderr or "")
    except subprocess.TimeoutExpired:
        return -9, "TIMEOUT"
    except Exception as e:
        return -1, f"{type(e).__name__}: {e}"


def drain_host(host):
    rc, out = run([SSH] + OPTS + [f"ADMIN@{host}",
                   r"powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\drain_zip.ps1"],
                  timeout=60)
    line = next((l.strip() for l in out.splitlines() if l.strip().startswith("ZIP ")), None)
    if not line:
        return 0, [], [], [], ("drain none" if rc == 0 else f"drain rc={rc}")

    parts = line.split()
    remote_zip, nfiles = parts[1], int(parts[2]) if len(parts) > 2 else 0

    tmp = tempfile.mkdtemp(prefix="spool_")
    local_zip = os.path.join(tmp, os.path.basename(remote_zip))
    rc, out = run([SCP] + OPTS + [f"ADMIN@{host}:{remote_zip.replace(chr(92), '/')}", local_zip],
                  timeout=120)
    if not os.path.exists(local_zip):
        shutil.rmtree(tmp, ignore_errors=True)
        return nfiles, [], [], [], f"scp failed rc={rc}"

    created, glob, at = [], [], []
    try:
        with zipfile.ZipFile(local_zip) as z:
            for name in z.namelist():
                if not name.lower().endswith(".txt"):
                    continue
                for ln in z.read(name).decode("utf-8", "replace").splitlines():
                    ln = ln.strip()
                    if ln.startswith("C|"):
                        p = ln.split("|", 3)
                        if len(p) == 4:
                            created.append(f"{p[1]}:{p[2]}:{p[3]}")
                    elif ln.startswith("G|"):
                        p = ln.split("|", 3)
                        if len(p) == 4:
                            row = f"{p[1]}:{p[2]}:{p[3]}"
                            created.append(row)
                            glob.append(row)
                            at.append({"user": p[1], "ts": int(time.time()), "src": "cdp-inline"})
    except Exception as e:
        shutil.rmtree(tmp, ignore_errors=True)
        return nfiles, [], [], [], f"unzip {type(e).__name__}"

    shutil.rmtree(tmp, ignore_errors=True)
    run([SSH] + OPTS + [f"ADMIN@{host}", f'del /q "{remote_zip}"'], timeout=30)
    return nfiles, created, glob, at, "ok"


def io_read(path):
    with open(path, encoding="utf-8", errors="replace") as fh:
        return fh.read()


def main():
    # Two instances draining at once both copy the same archive before the box
    # deletes it, which double-appends those rows (measured ~2% dupes). The lock
    # keeps one drainer at a time; a stale lock older than 10 min is taken over.
    lock = os.path.join(REPO, ".rental_sync.lock")
    stale = True
    try:
        if os.path.exists(lock):
            age = time.time() - os.path.getmtime(lock)
            try:
                import psutil
                held_by = int(io_read(lock).strip() or 0)
                alive = held_by > 0 and psutil.pid_exists(held_by)
            except Exception:
                alive = age < 300
            stale = (not alive) or age > 600
        if not stale:
            log("lock held, skipping"); say("lock held, skipping")
            return
        with open(lock, "w", encoding="utf-8") as fh:
            fh.write(str(os.getpid()))
    except Exception:
        pass

    try:
        return _drain_all()
    finally:
        try:
            os.remove(lock)
        except Exception:
            pass


def _drain_all():
    n_files = n_created = n_glob = 0
    created_rows, glob_rows, at_rows = [], [], []
    notes = []

    for host in HOSTS:
        n, c, g, a, note = drain_host(host)
        n_files += n
        n_created += len(c)
        n_glob += len(g)
        created_rows += c
        glob_rows += g
        at_rows += a
        if note != "ok":
            notes.append(f"{host}:{note}")

    if created_rows:
        with open(os.path.join(REPO, "created.txt"), "a", encoding="utf-8") as fh:
            fh.write("\n".join(created_rows) + "\n")
    if glob_rows:
        with open(os.path.join(REPO, "bypass_result.txt"), "a", encoding="utf-8") as fh:
            fh.write("\n".join(glob_rows) + "\n")
    if at_rows:
        with open(os.path.join(REPO, "bypass_at.jsonl"), "a", encoding="utf-8") as fh:
            for a in at_rows:
                fh.write(json.dumps(a) + "\n")

    log(f"py transfer files={n_files} created={n_created} globalized={n_glob}"
        + (" " + " ".join(notes) if notes else ""))
    say(f"files={n_files} created={n_created} globalized={n_glob} " + " ".join(notes))


if __name__ == "__main__":
    main()
