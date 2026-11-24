"""Screen the proxy pool for PerimeterX mintability.

A proxy can be perfectly alive (HTTP 200 through it) yet PX's collector will
withhold `_px3` because of the exit IP's reputation - `422 CAPTCHA_UNSOLVABLE`.
This pre-filter mints one cookie set per proxy in parallel and writes the ones
that actually produce `_px3` to `proxy_good.txt`, which `run_signup_batch.py`
prefers over the raw pool.

Usage:  py -3 -u mint_health.py [--workers 6]
"""
import argparse
import concurrent.futures
import os
import pathlib
import time

import proxy_config
import px_solver

HERE = pathlib.Path(__file__).parent
GOOD = HERE / "proxy_good.txt"
KEEP = HERE / "proxy_keep.txt"   # ts<TAB>proxy line, reused while still mintable


def line_of(cfg):
    """Rebuild the proxy.txt line for a parsed config."""
    if cfg.get("user"):
        return f"{cfg['user']}:{cfg['password']}@{cfg['host']}:{cfg['port']}"
    return f"{cfg['host']}:{cfg['port']}"


def mintable(cfg):
    t0 = time.time()
    try:
        out = px_solver.solve_px(
            os.environ.get("PX_SOLVER_PROVIDER", "halva,solvehub"),
            "https://www.roblox.com/createaccount",
            proxy_config.url(cfg), "", "PXbf8PROpW")
        cookies = sorted((out.get("cookies") or {}))
        return cfg, "_px3" in cookies, f"{time.time()-t0:.1f}s", cookies
    except Exception as exc:
        return cfg, False, f"{time.time()-t0:.1f}s", str(exc)[:90]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--workers", type=int, default=6)
    args = ap.parse_args()

    px_solver.load_env()
    cfgs = proxy_config.load_all()
    print(f"proxy.txt: {len(cfgs)} entries — mint screening ...", flush=True)

    good, bad = [], []
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as ex:
        for cfg, ok, took, detail in ex.map(mintable, cfgs):
            tag = f"{cfg.get('user', '')}@{cfg['host']}:{cfg['port']}"
            if ok:
                good.append(tag)
                print(f"MINT OK   {tag:32} {took}", flush=True)
            else:
                bad.append(tag)
                print(f"no mint   {tag:32} {took}  {detail}", flush=True)

    GOOD.write_text("\n".join(good) + ("\n" if good else ""), encoding="utf-8")
    print(f"\nmintable: {len(good)}/{len(cfgs)} -> {GOOD.name}")
    return 0 if good else 3


if __name__ == "__main__":
    raise SystemExit(main())
