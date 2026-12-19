"""ipguard.py — tunnel-health guard for the 20-emulator fleet (called from heal20 every 5 min).

Reads each emulator's real exit IP (curl api.ipify.org from inside the VM) and flags:
  dead -> empty answer (OpenVPN tunnel down)
  host -> exit IP == this host's public IP (VPN dropped, traffic fell back on the host uplink)
  dup  -> two emulators sharing one exit IP
Rotates flagged emulators via rot_one.py (subprocess, own AJ_SERIAL) — at most MAXROT per run.
Status -> ipguard.txt (first line for heal20.log) + append to ipguard.log.
"""
import os
import subprocess
import sys
import time
from collections import defaultdict

BASE = r"C:\px-signup"
sys.path.insert(0, BASE)
import autojoin as aj  # noqa: E402

OUT = os.path.join(BASE, "ipguard.txt")
LOG = os.path.join(BASE, "ipguard.log")
MAXROT = int(sys.argv[1]) if len(sys.argv) > 1 else int(os.environ.get("IPGUARD_MAXROT", "1") or 0)


def busy_serials():
    """Serials mid-account right now (fresh claim with that serial in its content) - leave them alone:
    the worker's own tunnel guard rotates on its schedule, and a UI rotation would collide with its taps."""
    busy = set()
    try:
        now = time.time()
        for fn in os.listdir(os.path.join(BASE, "claims")):
            if not fn.endswith(".claim"):
                continue
            p = os.path.join(BASE, "claims", fn)
            try:
                if now - os.path.getmtime(p) < 1200:
                    with open(p, encoding="utf-8", errors="ignore") as fh:
                        busy.add(fh.read().split()[0])
            except OSError:
                pass
    except OSError:
        pass
    return busy


def main():
    t0 = time.time()
    ips = {s: aj.dev_ip(s) for s in aj.SERIALS}
    hi = aj.host_ip()
    bad = []
    for s, ip in ips.items():
        if not ip:
            bad.append((s, "dead"))
        elif hi and ip == hi:
            bad.append((s, "host"))
    groups = defaultdict(list)
    for s, ip in ips.items():
        if ip and (not hi or ip != hi):
            groups[ip].append(s)
    for ip, ss in groups.items():
        if len(ss) > 1:
            for s in ss[1:]:
                bad.append((s, "dup"))
    busy = busy_serials()
    head = "%s ok=%d/%d host=%s bad=%s" % (
        time.strftime("%H:%M:%S"), len(ips) - len(bad), len(ips), hi,
        ",".join("%s:%s" % (s[-4:], w) for s, w in bad) or "-")
    lines = [head]
    rot = 0
    for s, why in bad:
        if rot >= MAXROT:
            break
        if s in busy:
            lines.append("skip %s (%s): busy" % (s[-4:], why))
            continue
        rot += 1
        try:
            r = subprocess.run([sys.executable, os.path.join(BASE, "rot_one.py"), s],
                               capture_output=True, timeout=420)
            tail = (r.stdout or b"").decode("utf-8", "replace").strip().splitlines()[-1:] or [""]
            lines.append("rot %s (%s): %s" % (s[-4:], why, tail[0][:120]))
        except Exception as e:
            lines.append("rot %s (%s) err %s" % (s[-4:], why, e))
    lines.append("took %ds rot=%d" % (time.time() - t0, rot))
    body = "\n".join(lines)
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(body)
    with open(LOG, "a", encoding="utf-8") as f:
        f.write(lines[0] + "\n")


if __name__ == "__main__":
    main()
