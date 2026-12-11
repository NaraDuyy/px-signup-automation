#!/usr/bin/env python3
"""Sandbox health check. Run this FIRST, and again after every change.

    python C:\\agent-work\\tools\\verify_env.py

Prints a PASS/FAIL line per check plus a short status block. Never prints
credentials: proxy results are reduced to exit IP + country.
"""
import json
import os
import re
import socket
import subprocess
import sys
import time

OK, BAD, WARN = "PASS", "FAIL", "WARN"
results = []


def add(name, state, detail=""):
    results.append((name, state, detail))
    print(f"[{state}] {name}" + (f"  --  {detail}" if detail else ""))


def check_python():
    v = sys.version_info
    add("python >= 3.11", OK if v >= (3, 11) else BAD, f"{v.major}.{v.minor}.{v.micro}")
    for mod in ("pythonnet", "requests", "websocket"):
        try:
            __import__(mod)
            add(f"module {mod}", OK)
        except Exception as e:
            add(f"module {mod}", BAD, type(e).__name__)


def check_webview2():
    key = r"HKLM\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}"
    try:
        out = subprocess.run(["reg", "query", key, "/v", "pv"], capture_output=True, text=True).stdout
        m = re.search(r"pv\s+REG_SZ\s+(\S+)", out)
        add("webview2 runtime", OK if m else BAD, m.group(1) if m else "not installed")
    except Exception as e:
        add("webview2 runtime", BAD, type(e).__name__)


def check_files():
    for p in (r"C:\px-signup", r"C:\px-signup\proxy.txt", r"C:\px-signup\cdp_live.jsonl"):
        add(f"exists {p}", OK if os.path.exists(p) else BAD)
    p = r"C:\px-signup\proxy.txt"
    if os.path.exists(p):
        with open(p, encoding="utf-8", errors="replace") as fh:
            lines = [l.strip() for l in fh if l.strip()]
        add("proxy pool populated", OK if lines else BAD, f"{len(lines)} lines")
        if lines:
            probe_pool(lines[:3])


def probe_pool(lines):
    import requests
    good = 0
    seen = []
    for line in lines:
        url = line if "://" in line else "http://" + line
        try:
            s = requests.Session()
            s.trust_env = False          # this box sets a dead HTTP_PROXY in its env
            r = s.get("http://ip-api.com/json/?fields=query,country",
                      proxies={"http": url, "https": url}, timeout=15)
            j = r.json()
            if j.get("country"):
                good += 1
                seen.append(f"{j['query']}/{j['country']}")
        except Exception:
            pass
    add("proxy lines reachable", OK if good else BAD, ", ".join(seen[:3]) or "none answered")


def check_fleet():
    try:
        out = subprocess.run(
            ["powershell", "-NoProfile", "-Command",
             "(Get-CimInstance Win32_Process -Filter \"Name='python.exe'\" | "
             "Where-Object { $_.CommandLine -match 'run_cdp_live|webview2_host' }).Count"],
            capture_output=True, text=True).stdout.strip()
        n = int(out or 0)
        add("fleet processes running", OK if n >= 20 else WARN, f"{n} python procs")
    except Exception as e:
        add("fleet processes running", WARN, type(e).__name__)
    try:
        out = subprocess.run(
            ["powershell", "-NoProfile", "-Command",
             "(Get-Process msedgewebview2 -ErrorAction SilentlyContinue | Measure-Object).Count"],
            capture_output=True, text=True).stdout.strip()
        add("webview2 children", OK if int(out or 0) > 0 else WARN, f"{out} procs")
    except Exception:
        pass


def check_freshness():
    p = r"C:\px-signup\cdp_live.jsonl"
    if not os.path.exists(p):
        return
    age = time.time() - os.path.getmtime(p)
    add("ledger fresh (<10 min)", OK if age < 600 else WARN, f"{age/60:.1f} min old")
    attempts = created = refused = 0
    try:
        with open(p, "rb") as fh:
            fh.seek(0, os.SEEK_END)
            size = fh.tell()
            fh.seek(max(0, size - 400_000))
            tail = fh.read().decode("utf-8", "replace").splitlines()[-800:]
        for line in tail:
            try:
                d = json.loads(line)
            except Exception:
                continue
            k = (d.get("kind") or "").lower()
            if k in ("attempt", "created", "refusal"):
                attempts += 1
                created += k == "created"
                refused += k == "refusal"
    except Exception:
        pass
    add("recent ledger activity", OK if attempts else WARN,
        f"attempts={attempts} created={created} refused={refused}")


def check_outbound():
    import requests
    try:
        s = requests.Session()
        s.trust_env = False
        ip = s.get("https://api.ipify.org", timeout=10).text.strip()
        add("sandbox direct egress", OK, ip)
        if ip and not ip.startswith("100."):
            add("direct egress is public (not tailnet)", OK, "expected for a sandbox host")
    except Exception as e:
        add("sandbox direct egress", WARN, type(e).__name__)


def main():
    print("=" * 62)
    print(" sandbox verify -- signup fleet")
    print("=" * 62)
    check_python()
    check_webview2()
    check_files()
    check_fleet()
    check_freshness()
    check_outbound()
    bad = [r for r in results if r[1] == BAD]
    print("-" * 62)
    print(f"{len(results) - len(bad)}/{len(results)} checks passed")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
