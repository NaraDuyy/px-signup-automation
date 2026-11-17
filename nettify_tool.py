#!/usr/bin/env python3
"""
nettify_tool.py - generate, test and maintain Nettify residential proxy lists.

Credentials are never stored in this file. First match wins:
  --creds-from FILE     user/password from the first line of an existing Nettify proxy list
  --from-api            from the Reseller API (needs env NETTIFY_API_KEY)  [untested, see `plans`]
  NETTIFY_USER + NETTIFY_PASS environment variables

Commands
  gen     generate proxy lines only (no network, uses no data)
  build   generate extra lines, test them, keep the N fastest with unique exit IPs
  check   test an existing list; --fix replaces dead / duplicate-IP lines
  plans   list your plans via the Reseller API (needs NETTIFY_API_KEY)

Examples
  python nettify_tool.py build --country FR --count 200 --server auto --creds-from old_list.txt
  python nettify_tool.py check list.txt --fix
  python nettify_tool.py gen --country DE --count 50 --server na --protocol http

Line format produced (sticky):
  socks5://USER-country-FR-session-ab12cd-time-120:PASS@eu.nettify.xyz:1080
Requires Python 3.8+ and curl on PATH. No third-party packages.
"""
import argparse
import csv
import json
import math
import os
import random
import re
import shutil
import string
import subprocess
import sys
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from statistics import median

try:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
except Exception:
    pass

SERVERS = ["eu", "eu-1", "na"]
DOMAIN = "nettify.xyz"
PORTS = {"socks5": 1080, "http": 8080}
API = "https://api.nettify.xyz"
SPEED_URLS = ["https://clientsettings.roblox.com/", "https://www.roblox.com/robots.txt"]
IPINFO = "http://ip-api.com/json/?fields=countryCode,city,isp,query"
IPONLY = "http://ip-api.com/json/?fields=query"
LINE_RE = re.compile(r"^(socks5|http)://([^:@]+):([^@]+)@([a-z0-9-]+)\.nettify\.xyz:(\d+)\s*$")


def log(msg):
    print(msg, flush=True)


# ---------------------------------------------------------------- generating
def sid(n=6):
    return "".join(random.choices(string.ascii_lowercase + string.digits, k=n))


def make_line(user, pw, server, proto, country, minutes):
    u = user
    if country:
        u += f"-country-{country.upper()}"
    u += f"-session-{sid()}-time-{minutes}"
    return f"{proto}://{u}:{pw}@{server}.{DOMAIN}:{PORTS[proto]}"


def parse_line(line):
    m = LINE_RE.match(line.strip())
    if not m:
        return None
    proto, u, pw, server, port = m.groups()
    c = re.search(r"-country-([A-Za-z]{2})(?:-|$)", u)
    t = re.search(r"-time-(\d+)", u)
    return dict(
        proto=proto, pw=pw, server=server,
        user=re.split(r"-(?:country|session|time|asn|state|city)-", u)[0],
        country=c.group(1).upper() if c else None,
        minutes=int(t.group(1)) if t else None,
    )


# ------------------------------------------------------------------- testing
def curl(line, url, want_body=False, timeout=20):
    proxy = line.replace("socks5://", "socks5h://", 1)  # let the proxy resolve DNS
    cmd = ["curl", "-s", "-m", str(timeout), "--proxy", proxy,
           "-o", "-" if want_body else os.devnull,
           "-w", "\n%{http_code} %{time_total}", url]
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8",
                           errors="replace", timeout=timeout + 5)
    except subprocess.TimeoutExpired:
        return "", "000", float(timeout)
    body, _, tail = (r.stdout or "").rpartition("\n")
    parts = tail.split()
    if len(parts) != 2:
        return body, "000", 0.0
    try:
        return body, parts[0], float(parts[1])
    except ValueError:
        return body, "000", 0.0


def _test_once(line, want_country, speed):
    out = {"ok": False, "err": None}
    body, code, _ = curl(line, IPINFO, True)
    if code != "200":
        out["err"] = f"no answer (http {code})"
        return out
    try:
        d = json.loads(body)
    except ValueError:
        out["err"] = "bad response"
        return out
    out.update(country=d.get("countryCode"), city=d.get("city"), isp=d.get("isp"), ip=d.get("query"))
    if want_country and out["country"] != want_country:
        out["err"] = f"exit in {out['country']}, wanted {want_country}"
        return out
    if speed:
        ts = [t for u in SPEED_URLS for _, c, t in [curl(line, u)] if c != "000"]
        if len(ts) < len(SPEED_URLS):
            out["err"] = f"target reachable {len(ts)}/{len(SPEED_URLS)}"
            return out
        out["roblox_ms"] = round(median(ts) * 1000)
    b2, c2, _ = curl(line, IPONLY, True)
    try:
        same = c2 == "200" and json.loads(b2).get("query") == out["ip"]
    except ValueError:
        same = False
    if not same:
        out["err"] = "IP changed (not sticky)"
        return out
    out["ok"] = True
    return out


def test_one(line, speed=True, retries=0):
    info = parse_line(line)
    res = {"line": line, "ok": False}
    for _ in range(retries + 1):
        res.update(_test_once(line, info["country"] if info else None, speed))
        if res["ok"]:
            break
    return res


def run(lines, speed, threads, retries=0):
    res = []
    with ThreadPoolExecutor(threads) as ex:
        for i, r in enumerate(ex.map(lambda l: test_one(l, speed, retries), lines), 1):
            res.append(r)
            if i % 100 == 0 or i == len(lines):
                log(f"  tested {i}/{len(lines)}, working {sum(x['ok'] for x in res)}")
    return res


def unique_by_ip(results):
    best = {}
    for r in results:
        if r["ok"]:
            cur = best.get(r["ip"])
            if cur is None or r.get("roblox_ms", 0) < cur.get("roblox_ms", 0):
                best[r["ip"]] = r
    return sorted(best.values(), key=lambda r: r.get("roblox_ms", 0))


# --------------------------------------------------------------- credentials
def api(path):
    key = os.environ.get("NETTIFY_API_KEY")
    if not key:
        sys.exit("Set the NETTIFY_API_KEY environment variable (dashboard -> reseller API key).")
    r = subprocess.run(["curl", "-s", "-m", "30", "-H", f"Authorization: Bearer {key}",
                        "-w", "\n%{http_code}", API + path],
                       capture_output=True, text=True, encoding="utf-8", errors="replace")
    body, _, code = (r.stdout or "").rpartition("\n")
    if code != "200":
        sys.exit(f"API {path} -> HTTP {code or 'no response'}: {body[:200]}")
    return json.loads(body)


def pick_plan(a):
    plans = api("/api/plans")
    plans = plans if isinstance(plans, list) else plans.get("plans", [])
    if getattr(a, "plan", None):
        plans = [p for p in plans if p.get("username") == a.plan]
    plans = [p for p in plans if p.get("enabled", True)]
    resi = [p for p in plans if "resid" in str(p.get("plan_type", "")).lower()]
    chosen = (resi or plans or [None])[0]
    if not chosen:
        sys.exit("No enabled plan found through the API.")
    return chosen


def get_creds(a):
    if a.creds_from:
        with open(a.creds_from, encoding="utf-8") as f:
            for l in f:
                p = parse_line(l)
                if p:
                    return p["user"], p["pw"]
        sys.exit("No valid Nettify proxy line in " + a.creds_from)
    if a.from_api:
        p = pick_plan(a)
        return p["username"], p["password"]
    u, p = os.environ.get("NETTIFY_USER"), os.environ.get("NETTIFY_PASS")
    if u and p:
        return u, p
    sys.exit("No credentials: use --creds-from FILE, --from-api, or set NETTIFY_USER and NETTIFY_PASS.")


# ------------------------------------------------------------------- outputs
def write_outputs(path, rows):
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(r["line"] for r in rows) + "\n")
    csv_path = os.path.splitext(path)[0] + ".csv"
    with open(csv_path, "w", encoding="utf-8", newline="") as f:
        w = csv.writer(f)
        w.writerow(["rank", "proxy", "country", "city", "isp", "exit_ip", "roblox_ms"])
        for i, r in enumerate(rows, 1):
            w.writerow([i, r["line"], r.get("country"), r.get("city"), r.get("isp"), r.get("ip"), r.get("roblox_ms", "")])
    return csv_path


def summarize(rows):
    if not rows:
        return
    ms = [r["roblox_ms"] for r in rows if "roblox_ms" in r]
    if ms:
        ms.sort()
        log(f"  speed ms: min={ms[0]} median={ms[len(ms)//2]} max={ms[-1]}")
    log(f"  countries: {Counter(r.get('country') for r in rows).most_common(5)}")
    log(f"  top ISPs : {Counter(r.get('isp') for r in rows).most_common(4)}")


# ------------------------------------------------------------------ commands
def cmd_gen(a):
    user, pw = get_creds(a)
    lines = [make_line(user, pw, a.server, a.protocol, a.country, a.minutes) for _ in range(a.count)]
    text = "\n".join(lines) + "\n"
    if a.out:
        with open(a.out, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
        log(f"wrote {len(lines)} untested lines to {a.out}")
    else:
        sys.stdout.write(text)


def pick_server(user, pw, a, speed):
    best, scores, pools = None, {}, {}
    for s in SERVERS:
        lines = [make_line(user, pw, s, a.protocol, a.country, a.minutes) for _ in range(a.probe)]
        res = run(lines, speed, a.threads)
        ok = [r for r in res if r["ok"]]
        pools[s] = res
        if len(ok) >= max(3, a.probe // 2):
            key = median(r.get("roblox_ms", 0) for r in ok)
            scores[s] = key
            log(f"  server {s}: {len(ok)}/{a.probe} working, median {key} ms")
        else:
            log(f"  server {s}: only {len(ok)}/{a.probe} working, skipped")
    if not scores:
        sys.exit("No server returned working proxies. Check the login, plan data left, or Nettify status.")
    best = min(scores, key=scores.get)
    log(f"best server: {best}")
    return best, pools[best]


def cmd_build(a):
    user, pw = get_creds(a)
    speed = not a.no_speed
    server, pool = a.server, []
    if server == "auto":
        log("probing servers...")
        server, pool = pick_server(user, pw, a, speed)
    first = max(math.ceil(a.count * a.oversample) - len(pool), 0)
    lines = [make_line(user, pw, server, a.protocol, a.country, a.minutes) for _ in range(first)]
    for rnd in range(4):
        if lines:
            log(f"round {rnd + 1}: testing {len(lines)} proxies on {server}")
            pool += run(lines, speed, a.threads)
        have = unique_by_ip(pool)
        log(f"  unique working IPs: {len(have)} / {a.count}")
        if len(have) >= a.count:
            break
        lines = [make_line(user, pw, server, a.protocol, a.country, a.minutes)
                 for _ in range((a.count - len(have)) * 2 + 20)]
    final = unique_by_ip(pool)[:a.count]
    errs = Counter(r["err"] for r in pool if not r["ok"])
    if errs:
        log(f"  rejected: {errs.most_common(4)}")
    if len(final) < a.count:
        log(f"WARNING: only {len(final)} unique working proxies found (wanted {a.count}); pool may be small.")
    out = a.out or f"nettify_{a.country or 'ANY'}_{server}_{len(final)}_{a.protocol}_sticky{a.minutes}.txt"
    csv_path = write_outputs(out, final)
    log(f"saved {len(final)} proxies -> {out} (+ {csv_path})")
    summarize(final)


def cmd_check(a):
    lines = [l.strip() for l in open(a.file, encoding="utf-8") if l.strip()]
    log(f"checking {len(lines)} proxies...")
    res = run(lines, a.speed, a.threads, retries=a.retries)
    seen, dupes = set(), []
    for i, r in enumerate(res):
        if r["ok"]:
            if r["ip"] in seen:
                dupes.append(i)
            seen.add(r["ip"])
    dead = [i for i, r in enumerate(res) if not r["ok"]]
    alive = [r for r in res if r["ok"]]
    log(f"alive: {len(alive)}/{len(lines)} | unique IPs: {len(seen)} | duplicate-IP lines: {len(dupes)}")
    log(f"countries: {dict(Counter(r.get('country') for r in alive))}")
    if dead:
        log(f"dead lines: {[i + 1 for i in dead]}")
        log(f"reasons: {Counter(res[i]['err'] for i in dead).most_common(4)}")
    if not a.fix or not (dead or dupes):
        return
    info = next((parse_line(l) for l in lines if parse_line(l)), None)
    if not info:
        sys.exit("cannot --fix: no valid Nettify line to copy settings from")
    bad = sorted(set(dead) | set(dupes))
    used = {r["ip"] for i, r in enumerate(res) if r["ok"] and i not in bad}
    todo = list(bad)
    for rnd in range(3):
        if not todo:
            break
        cands = [make_line(info["user"], info["pw"], info["server"], info["proto"],
                           info["country"], info["minutes"] or 120) for _ in range(len(todo) * 3 + 5)]
        for r in run(cands, a.speed, a.threads):
            if todo and r["ok"] and r["ip"] not in used:
                used.add(r["ip"])
                lines[todo.pop(0)] = r["line"]
    shutil.copyfile(a.file, a.file + ".bak")
    with open(a.file, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    log(f"replaced {len(bad) - len(todo)}/{len(bad)} bad lines in {a.file} (backup: {a.file}.bak)")
    log("re-checking the fixed file...")
    final = run(lines, a.speed, a.threads, retries=a.retries)
    log(f"final: alive {sum(r['ok'] for r in final)}/{len(lines)}, unique IPs {len({r['ip'] for r in final if r['ok']})}")


def cmd_plans(a):
    plans = api("/api/plans")
    plans = plans if isinstance(plans, list) else plans.get("plans", [])
    if not plans:
        log("no plans returned")
    for p in plans:
        u = p.get("usage", {}) or {}
        left = u.get("remainder_bytes")
        left_gb = f"{int(left) / 1024**3:.2f} GB left" if left not in (None, "") else "n/a"
        pw = p.get("password", "")
        shown = pw if a.show_password else (pw[:2] + "*" * max(len(pw) - 2, 0))
        log(f"{p.get('username')}  type={p.get('plan_type')}  enabled={p.get('enabled')}  "
            f"{left_gb}  used_mb={u.get('used_mb')}  password={shown}")


# ------------------------------------------------------------------ cli
def main():
    common = argparse.ArgumentParser(add_help=False)
    common.add_argument("--creds-from", metavar="FILE", help="read user/password from an existing proxy list")
    common.add_argument("--from-api", action="store_true", help="get user/password from the Reseller API")
    common.add_argument("--plan", help="plan username to use with --from-api")
    common.add_argument("--threads", type=int, default=60)

    gen_args = argparse.ArgumentParser(add_help=False)
    gen_args.add_argument("--country", help="ISO code, e.g. FR (omit for worldwide)")
    gen_args.add_argument("--count", type=int, default=200)
    gen_args.add_argument("--protocol", choices=["socks5", "http"], default="socks5")
    gen_args.add_argument("--minutes", type=int, default=120, help="sticky time in minutes")
    gen_args.add_argument("--out", help="output file")

    ap = argparse.ArgumentParser(description="Nettify proxy generator / tester", parents=[])
    sub = ap.add_subparsers(dest="cmd", required=True)

    g = sub.add_parser("gen", parents=[common, gen_args], help="generate untested lines")
    g.add_argument("--server", choices=SERVERS, default="eu")
    g.set_defaults(fn=cmd_gen)

    b = sub.add_parser("build", parents=[common, gen_args], help="generate + test + keep the best N")
    b.add_argument("--server", choices=SERVERS + ["auto"], default="auto")
    b.add_argument("--oversample", type=float, default=1.5, help="test this many times COUNT first")
    b.add_argument("--probe", type=int, default=20, help="sessions per server when --server auto")
    b.add_argument("--no-speed", action="store_true", help="skip the Roblox timing (cheaper, faster)")
    b.set_defaults(fn=cmd_build)

    c = sub.add_parser("check", parents=[common], help="test an existing list")
    c.add_argument("file")
    c.add_argument("--fix", action="store_true", help="replace dead / duplicate-IP lines")
    c.add_argument("--speed", action="store_true", help="also time Roblox endpoints")
    c.add_argument("--retries", type=int, default=1)
    c.set_defaults(fn=cmd_check)

    p = sub.add_parser("plans", help="list plans via the Reseller API")
    p.add_argument("--show-password", action="store_true")
    p.set_defaults(fn=cmd_plans)

    a = ap.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
