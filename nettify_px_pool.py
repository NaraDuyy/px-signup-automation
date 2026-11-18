"""Top up the proxy pool with FRESH Nettify residential sessions that PX accepts.

Nettify sessions are free to mint (a new `-session-XXXXXX` = a new exit IP), but
PerimeterX only issues `_px3` for some exits. So: generate sessions in batches,
test each by minting through it, keep the ones that come back with `_px3`, and
write them out in `proxy.txt` format. Replaces the old DC list, which decays to
zero mintable within hours.

Usage:
  py -3 -u nettify_px_pool.py --want 8 --max-lines 40
  py -3 -u nettify_px_pool.py --want 6 --out proxy.txt --creds-file nettify_creds.txt
"""
import argparse
import os
import pathlib
import sys
import time
from concurrent.futures import ThreadPoolExecutor

HERE = pathlib.Path(__file__).parent
DEFAULT_LIST = pathlib.Path(
    os.environ.get("NETTIFY_LIST",
                   r"C:\Users\ADMIN\Documents\ProxyNettify\nettify_FR_eu_200_socks5_sticky120.txt"))
sys.path.insert(0, str(pathlib.Path(os.environ.get(
    "NETTIFY_DIR", r"C:\Users\ADMIN\Documents\ProxyNettify"))))
sys.path.insert(0, str(HERE))

import px_solver  # noqa: E402
import proxy_config  # noqa: E402,F401  (keeps proxy.txt parsing consistent)

try:
    import nettify_tool as nt  # noqa: E402
except Exception as exc:                                  # pragma: no cover
    raise SystemExit(f"cannot import nettify_tool: {exc}")


def default_creds():
    """Prefer a creds file shipped next to the script (VPS), else the Documents copy."""
    local = HERE / "nettify_creds.txt"
    return local if local.exists() else DEFAULT_LIST


def load_creds(path):
    line = next((l.strip() for l in path.read_text(encoding="utf-8", errors="replace").splitlines()
                 if l.strip()), None)
    if not line:
        raise SystemExit(f"no proxy line in {path}")
    info = nt.parse_line(line)
    if not info:
        raise SystemExit(f"cannot parse the first line of {path}")
    return info


def mint_one(line):
    """Mint through one session; return (ok, exit_ip, elapsed, detail)."""
    proxy_cfg = proxy_config.parse(line.replace("http://", "http://", 1), "eu.nettify.xyz")
    t0 = time.time()
    try:
        out = px_solver.solve_px("halva", "https://www.roblox.com/createaccount",
                                 proxy_config.url(proxy_cfg),
                                 os.environ["PX_SOLVER_KEY"], "PXbf8PROpW")
        cookies = sorted(out.get("cookies") or {})
        return "_px3" in cookies, line, f"{time.time()-t0:.1f}s", f"cookies={cookies}"
    except Exception as exc:
        return False, line, f"{time.time()-t0:.1f}s", str(exc)[:90]


KEEP = HERE / "proxy_keep.txt"
KEEP_TTL = 45 * 60          # reuse a proven exit for this long before re-testing


def load_keep():
    """Proven proxies from mint_health, newest first, restricted to the TTL."""
    if not KEEP.exists():
        return []
    now = time.time()
    rows = []
    for line in KEEP.read_text(encoding="utf-8", errors="replace").splitlines():
        ts, _, proxy = line.partition("	")
        try:
            age = now - float(ts)
        except ValueError:
            continue
        if proxy.strip() and age < KEEP_TTL:
            rows.append(proxy.strip())
    return rows


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--want", type=int, default=8, help="accepted proxies wanted")
    ap.add_argument("--max-lines", type=int, default=60, help="sessions to generate at most")
    ap.add_argument("--batch", type=int, default=10, help="sessions per round")
    ap.add_argument("--countries", default=os.environ.get("NETTIFY_COUNTRIES", "ES,US,DE,FR,BE,PL"),
                    help="comma list rotated per session (PX accepts ~50%% overall; "
                         "ES/US/DE/FR/BE/PL pass, NL/GB refused)")
    ap.add_argument("--server", default="eu")
    ap.add_argument("--minutes", type=int, default=240, help="sticky session lifetime")
    ap.add_argument("--out", default="proxy.txt")
    ap.add_argument("--creds-file", default=None)
    ap.add_argument("--workers", type=int, default=4)
    args = ap.parse_args()

    px_solver.load_env()
    info = load_creds(pathlib.Path(args.creds_file) if args.creds_file else default_creds())
    countries = [c.strip().upper() for c in args.countries.split(",") if c.strip()]
    print(f"plan: {info['user']} via {args.server} | countries {countries} | "
          f"want {args.want}, max {args.max_lines} sessions", flush=True)

    import random
    accepted, seen_ips, tried = [], set(), 0

    # 1) try the exits that already proved mintable before spending new sessions
    for proxy in load_keep():
        if len(accepted) >= args.want:
            break
        cfg = proxy_config.parse(proxy, "eu.nettify.xyz")
        if not cfg:
            continue
        ok, line, took, detail = mint_one(proxy_config.url(cfg))
        if ok:
            accepted.append(proxy)
            print(f"  REUSE {proxy.split('@')[-1]:20} {took}", flush=True)
        else:
            print(f"  stale {proxy.split('@')[-1]:20} {took} {detail[:50]}", flush=True)
    if accepted:
        print(f"  reused {len(accepted)} of {args.want} wanted", flush=True)
    while len(accepted) < args.want and tried < args.max_lines:
        n = min(args.batch, args.max_lines - tried)
        lines = [nt.make_line(info["user"], info["pw"], args.server, "http",
                              random.choice(countries), args.minutes) for _ in range(n)]
        tried += n
        alive = [r for r in nt.run(lines, False, args.workers) if r["ok"]]
        if not alive:
            print(f"  round: {n} sessions, 0 alive — plan out of data or blocked", flush=True)
            break
        with ThreadPoolExecutor(max_workers=args.workers) as ex:
            results = list(ex.map(lambda r: (mint_one(r["line"]), r.get("ip"), r.get("isp")), alive))
        for (ok, line, took, detail), ip, isp in results:
            cc = line.split("-country-")[1][:2] if "-country-" in line else "--"
            if ok and ip not in seen_ips:
                seen_ips.add(ip)
                accepted.append(line)
                print(f"  ACCEPT {cc} {ip:16} {(isp or '')[:26]:26} {took}", flush=True)
            elif not ok:
                print(f"  refuse {cc} {ip or '-':16} {took:7} {detail[:56]}", flush=True)
        print(f"  progress: {len(accepted)}/{args.want} accepted, {tried}/{args.max_lines} "
              f"sessions tried", flush=True)

    if not accepted:
        print("no mintable proxies found", flush=True)
        return 3
    out = HERE / args.out
    out.write_text("\n".join(accepted) + "\n", encoding="utf-8")
    # remember what minted so the next run can reuse these exits first
    now = int(time.time())
    old = {}
    if KEEP.exists():
        for row in KEEP.read_text(encoding="utf-8", errors="replace").splitlines():
            ts, _, proxy = row.partition("\t")
            if proxy.strip():
                old[proxy.strip()] = ts
    for proxy in accepted:
        old[proxy] = str(now)
    KEEP.write_text("".join(f"{ts}\t{proxy}\n" for proxy, ts in old.items()),
                    encoding="utf-8")
    print(f"wrote {len(accepted)} proxies -> {out}", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
