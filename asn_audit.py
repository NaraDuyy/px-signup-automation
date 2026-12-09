"""Probe every line once and classify its exit ASN as consumer ISP or hosting."""
import collections
import csv
import os
import re
from concurrent.futures import ThreadPoolExecutor, as_completed

import requests

base = os.path.dirname(os.path.abspath(__file__))
rows = [l.strip() for l in open(os.path.join(base, "proxy.txt"), encoding="utf-8", errors="replace") if l.strip()]

HOSTING = re.compile(
    r"flash edge|vault|digitalocean|amazon|aws|google|microsoft|azure|ovh|hetzner|contabo|"
    r"linode|vultr|leaseweb|choopa|colocrossing|psychz|quadranet|server|cargo|hosting|cloud|"
    r"datacenter|data center|m247|gtt|cogent|equinix|internap|constant host|interserver|"
    r"nexcess|multacom|egihosting|sharktech|purevoltage|zenlayer|managed|colo",
    re.I,
)

def probe(line):
    tag = "cp" if "coldproxy" in line else ("vp" if "vaultproxies" in line else "other")
    try:
        r = requests.get("https://ipinfo.io/json", proxies={"http": line, "https": line}, timeout=25)
        d = r.json()
        org = d.get("org", "")
        asn = org.split()[0] if org else ""
        name = org.split(" ", 1)[1] if " " in org else org
        kind = "hosting" if HOSTING.search(name) else ("consumer" if asn else "unknown")
        return tag, d.get("ip", ""), asn, name, kind
    except Exception as e:
        return tag, "", "", f"ERR {type(e).__name__}", "error"

res = []
with ThreadPoolExecutor(max_workers=8) as ex:
    futs = {ex.submit(probe, r): r for r in rows}
    for f in as_completed(futs):
        res.append(f.result())

with open(os.path.join(base, "asn_audit.csv"), "w", newline="", encoding="utf-8") as fh:
    w = csv.writer(fh)
    w.writerow(["provider", "ip", "asn", "org", "kind"])
    w.writerows(res)

for tag in ("cp", "vp", "other"):
    sub = [r for r in res if r[0] == tag]
    if not sub:
        continue
    c = collections.Counter(r[4] for r in sub)
    ips = len({r[1] for r in sub if r[1]})
    print(f"{tag}: n={len(sub)} ips={ips} " + " ".join(f"{k}={v}" for k, v in c.most_common()))
    top = collections.Counter(f"{r[2]} {r[3][:34]}" for r in sub if r[4] in ("consumer", "hosting"))
    for k, v in top.most_common(5):
        print(f"    {v:3d}  {k}")
