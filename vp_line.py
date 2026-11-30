"""Mint fresh VaultProxies session lines (one per account) and keep only live ones.

Each call asks VaultProxies for a new login; a new login means a new exit IP,
which is what per-account rotation needs. Output: proxy_live.txt (host:port:user:pass).
"""
import pathlib
import random
import string
import subprocess

import requests


def key():
    for line in pathlib.Path("vaultproxies_key.txt").read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line.startswith("KEY="):
            return line.split("=", 1)[1].strip()
    raise SystemExit("no key")


def mint(n):
    H = {"X-API-Key": key(), "Content-Type": "application/json"}
    out = []
    for _ in range(n):
        r = requests.post("https://vaultproxies.net/api/customer/proxies/generate",
                          headers=H, json={"service_id": 10730, "plan_key": "dc_unlim",
                                           "country": "us", "protocol": "HTTP",
                                           "format": "ip:port:user:pass"}, timeout=60)
        if r.status_code != 200:
            print("mint failed", r.status_code, r.text[:80])
            continue
        g = (r.json().get("generations") or [{}])[0]
        if g.get("hostname"):
            out.append("%s:%s:%s:%s" % (g["hostname"], g["port"],
                                        g["username"], g["password"]))
    return out


def live(line, i):
    parts = line.split(":")
    h, p, u, pw = parts[0], parts[1], parts[2], ":".join(parts[3:])
    r = subprocess.run(["curl", "-s", "-m", "15", "-o", "NUL", "-w", "%{http_code}",
                        "-x", "http://%s:%s" % (h, p), "-U", "%s:%s" % (u, pw),
                        "https://api.ipify.org"], capture_output=True, text=True)
    code = (r.stdout or "").strip()[-3:]
    print("line %d: %s" % (i, "alive" if code == "200" else "dead " + code))
    return code == "200"


if __name__ == "__main__":
    n = 4
    made = mint(n)
    print("minted:", len(made))
    good = [l for i, l in enumerate(made) if live(l, i)]
    pathlib.Path("proxy_live.txt").write_text("\n".join(good) + "\n", encoding="utf-8")
    print("alive:", len(good), "-> proxy_live.txt")
