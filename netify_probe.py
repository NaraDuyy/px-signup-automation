"""Mint through the Netify residential sessions and print the exact Halva verdict."""
import os
import pathlib
import re
import time

import proxy_config
import px_solver

px_solver.load_env()
lines = [l.strip() for l in pathlib.Path(r"C:\Users\ADMIN\Desktop\proxy.txt")
         .read_text(encoding="utf-8", errors="replace").splitlines()
         if "nettify" in l.lower()]
print(f"netify entries: {len(lines)}")
for line in lines[:3]:
    cfg = proxy_config.parse(line, "eu.nettify.xyz")
    label = re.sub(r":([^:@]+)@", ":***@", line)[:60]
    t0 = time.time()
    try:
        out = px_solver.solve_px("halva", "https://www.roblox.com/createaccount",
                                 proxy_config.url(cfg), os.environ["PX_SOLVER_KEY"],
                                 "PXbf8PROpW")
        print("OK  ", label, f"{time.time()-t0:.1f}s", sorted(out.get("cookies") or {}),
              "| raw:", str(out)[:160])
    except Exception as exc:
        print("FAIL", label, f"{time.time()-t0:.1f}s", str(exc)[:200])
