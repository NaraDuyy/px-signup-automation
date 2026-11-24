"""Keep a standing stock of PX-mintable proxy exits so signups never wait.

Nettify sessions are cheap to generate but PX only mints through some exits, and
a minted exit decays within tens of minutes. So this runs on a schedule and
maintains `proxy_ready.txt`:

  ts<TAB>user:pass@host:port      (age < TTL counts as ready)

Every run: drop expired entries, reuse whatever still mints, mint new sessions
for the shortfall, then publish the survivors to `proxy.txt` (what the signup
batch consumes). Exits that fail are simply dropped.

Schedule it every ~10 minutes on the production host:
  schtasks /create /tn px-keeper /tr "cmd /c C:\\px-signup\\keeper.bat" /sc minute /mo 10 /f
"""
import argparse
import os
import pathlib
import sys
import time
from concurrent.futures import ThreadPoolExecutor

HERE = pathlib.Path(__file__).parent
READY = HERE / "proxy_ready.txt"
KEEP = HERE / "proxy_keep.txt"
DEFAULT_TTL = 30 * 60

sys.path.insert(0, str(pathlib.Path(os.environ.get(
    "NETTIFY_DIR", r"C:\Users\ADMIN\Documents\ProxyNettify"))))
sys.path.insert(0, str(HERE))

import proxy_config  # noqa: E402
import px_solver  # noqa: E402

try:
    import nettify_tool as nt  # noqa: E402
except Exception as exc:                                   # pragma: no cover
    raise SystemExit(f"cannot import nettify_tool: {exc}")


def read_ready(ttl):
    now = time.time()
    rows = []
    if READY.exists():
        for line in READY.read_text(encoding="utf-8", errors="replace").splitlines():
            ts, _, proxy = line.partition("\t")
            try:
                if now - float(ts) < ttl and proxy.strip():
                    rows.append((float(ts), proxy.strip()))
            except ValueError:
                continue
    rows.sort(reverse=True)
    return [p for _, p in rows]


def mint(line):
    cfg = proxy_config.parse(line, "eu.nettify.xyz")
    if not cfg:
        return line, False, "unparsed"
    t0 = time.time()
    try:
        out = px_solver.solve_px(
            os.environ.get("PX_SOLVER_PROVIDER", "halva,solvehub"),
            "https://www.roblox.com/createaccount",
            proxy_config.url(cfg), "", "PXbf8PROpW")
        ok = "_px3" in (out.get("cookies") or {})
        return line, ok, f"{time.time()-t0:.1f}s"
    except Exception as exc:
        return line, False, str(exc)[:230]


def creds():
    p = HERE / "nettify_creds.txt"
    if not p.exists():
        raise SystemExit("nettify_creds.txt missing")
    info = nt.parse_line(next(l.strip() for l in
                              p.read_text(encoding="utf-8", errors="replace").splitlines()
                              if l.strip()))
    if not info:
        raise SystemExit("cannot parse nettify_creds.txt")
    return info


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--want", type=int, default=int(os.environ.get("POOL_READY", "8")))
    ap.add_argument("--ttl", type=int, default=int(os.environ.get("POOL_TTL_MIN", "30")) * 60)
    ap.add_argument("--countries", default=os.environ.get("NETTIFY_COUNTRIES",
                                                         "ES,US,DE,FR,BE,PL"))
    ap.add_argument("--max-new", type=int, default=24, help="candidates per round (rounds repeat until --want)")
    ap.add_argument("--budget-s", type=int, default=240,
                    help="stop minting after this many seconds (keep under the keeper interval)")
    ap.add_argument("--workers", type=int, default=4)
    args = ap.parse_args()

    px_solver.load_env()
    ready = read_ready(args.ttl)
    print(f"stock: {len(ready)} ready (ttl {args.ttl//60}m), want {args.want}", flush=True)

    kept = []
    if ready:
        with ThreadPoolExecutor(max_workers=args.workers) as ex:
            for line, ok, detail in ex.map(mint, ready[:args.want * 2]):
                if ok and len(kept) < args.want:
                    kept.append(line)
                    print(f"  keep  {line.split('@')[-1]:20} {detail}", flush=True)
                else:
                    print(f"  drop  {line.split('@')[-1]:20} {detail}", flush=True)

    if len(kept) < args.want:
        info = creds()
        countries = [c.strip().upper() for c in args.countries.split(",") if c.strip()]
        import random
        # Mint until the TARGET is reached, not until N candidates were tried:
        # ~30% of candidates are accepted, so a fixed --max-new of 12 leaves ~4
        # usable and the pool starves (measured: batches returning +0 on 2-5
        # exits). Bounded by --budget-s so a run still fits its interval.
        deadline = time.time() + args.budget_s
        rounds = 0
        while len(kept) < args.want and time.time() < deadline:
            rounds += 1
            shortfall = args.want - len(kept)
            batch = min(args.max_new, max(shortfall * 3, 6))
            lines = [nt.make_line(info["user"], info["pw"], "eu", "http",
                                  random.choice(countries), 240) for _ in range(batch)]
            alive = [r for r in nt.run(lines, False, args.workers) if r["ok"]]
            print(f"  round {rounds}: {len(alive)}/{batch} alive, minting "
                  f"(need {shortfall}) ...", flush=True)
            if not alive:
                time.sleep(2)
                continue
            with ThreadPoolExecutor(max_workers=args.workers) as ex:
                for line, ok, detail in ex.map(mint, [r["line"] for r in alive]):
                    if ok and len(kept) < args.want:
                        kept.append(line)
                        print(f"  MINT  {line.split('@')[-1]:20} {detail}", flush=True)
                    elif not ok:
                        print(f"  fail  {line.split('@')[-1]:20} {detail}", flush=True)
        print(f"  minted until target: {len(kept)}/{args.want} in {rounds} round(s)", flush=True)

    now = int(time.time())
    READY.write_text("".join(f"{now}\t{line}\n" for line in kept), encoding="utf-8")
    (HERE / "proxy.txt").write_text("\n".join(kept) + ("\n" if kept else ""), encoding="utf-8")
    KEEP.write_text("".join(f"{now}\t{line}\n" for line in kept), encoding="utf-8")
    print(f"stock now {len(kept)}/{args.want} -> proxy.txt", flush=True)
    return 0 if kept else 3


if __name__ == "__main__":
    raise SystemExit(main())
