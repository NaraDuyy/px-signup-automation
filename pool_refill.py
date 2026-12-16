# pool_refill.py - top up C:\px-signup\vpn\pool from the live VPN Gate list.
# Run on hoang10 (scheduled every 30 min): fetches the current list, and for every
# non-public server whose HostName is not already in the manifest, writes a new
# config (inline auth-user-pass) and appends it to manifest.txt.
import base64
import csv
import io
import os
import re
import time
import urllib.request

BASE = r"C:\px-signup"
POOL = os.path.join(BASE, "vpn", "pool")
MAN = os.path.join(POOL, "manifest.txt")
LOG = os.path.join(BASE, "vpn", "pool_refill.log")
SKIP = {"vpn882137227", "vpn498800789", "vpn961095558"}  # hosts currently in use


def log(msg):
    try:
        with open(LOG, "a", encoding="utf-8") as f:
            f.write(time.strftime("%m-%d %H:%M:%S ") + msg + "\n")
    except Exception:
        pass


def main():
    try:
        raw = urllib.request.urlopen("https://www.vpngate.net/api/iphone/", timeout=60).read().decode("utf-8", "replace")
    except Exception as e:
        log("fetch err %r" % e)
        return
    rr = list(csv.reader(io.StringIO(raw)))
    if len(rr) < 3:
        log("short csv")
        return
    hdr = rr[1]
    hdr[0] = hdr[0].lstrip("#")
    rows = [dict(zip(hdr, r)) for r in rr[2:] if len(r) >= 15]
    have = set()
    if os.path.exists(MAN):
        for l in open(MAN, encoding="utf-8"):
            p = l.split()
            if len(p) >= 2:
                have.add(p[1])
    added = 0
    ts = int(time.time()) % 100000000
    with open(MAN, "a", encoding="utf-8", newline="\n") as man:
        for r in rows:
            hn = r.get("HostName") or ""
            if not hn or hn.startswith("public-vpn") or hn in SKIP or hn in have:
                continue
            if not r.get("OpenVPN_ConfigData_Base64"):
                continue
            try:
                txt = base64.b64decode(r["OpenVPN_ConfigData_Base64"]).decode("utf-8", "replace").replace("\r\n", "\n")
            except Exception:
                continue
            m = re.search(r"^remote\s+(\S+)\s+(\d+)", txt, re.M)
            if not m:
                continue
            if "#auth-user-pass" in txt:
                txt = txt.replace("#auth-user-pass", "<auth-user-pass>\nvpn\nvpn\n</auth-user-pass>")
            fn = "r%d_%s.ovpn" % (ts + added, hn)
            try:
                with open(os.path.join(POOL, fn), "w", encoding="utf-8", newline="\n") as f:
                    f.write(txt)
            except Exception as e:
                log("write %s err %r" % (fn, e))
                continue
            sp = int(float(r.get("Speed") or 0)) // 1000000
            man.write("%s %s %s %s %s %d\n" % (fn, hn, m.group(1), m.group(2), r.get("CountryShort") or "??", sp))
            have.add(hn)
            added += 1
    log("refill: rows=%d added=%d manifest=%d" % (len(rows), added, len(have)))


if __name__ == "__main__":
    main()
