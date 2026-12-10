"""Ask the hold-specific solver for our app's widget and show exactly what comes back.

halva PerimeterXHoldProxyless is the one task type built for the press-and-hold widget
our page actually shows - never exercised before because the key lives under
PX_SOLVER_KEY. Prints field names, lengths and the token prefix only.
"""
import json
import sys
import time

sys.path.insert(0, r"C:\Users\ADMIN\Desktop\roblox-account-checker")
from px_solver import halva_balance, solve_px  # noqa: E402
import os

KEY = os.environ.get("PX_SOLVER_KEY", "")
PROXY = open(r"C:/Users/ADMIN/AppData/Local/hermes/cache/scratch/one_pool.txt",
             encoding="utf-8").read().strip()
APP = "PXbf8PROpW"
URL = "https://www.roblox.com/createaccount"

try:
    print("balance:", halva_balance(KEY))
except Exception as e:
    print("balance ERR", type(e).__name__, str(e)[:120])

t0 = time.time()
try:
    out = solve_px("halva", URL, PROXY, KEY, APP, hold=True)
except Exception as e:
    print("hold_solve ERR", type(e).__name__, str(e)[:300])
    raise SystemExit

print("elapsed_s:", round(time.time() - t0, 1))
print("top_keys:", sorted(out))
tok = out.get("token") or ""
print("token_len:", len(tok), "| prefix:", tok[:28])
print("cookies:", {k: len(v) for k, v in (out.get("cookies") or {}).items()})
print("user_agent:", (out.get("user_agent") or "")[:70])
print("headers:", list((out.get("headers") or {}).keys()))
raw = out.get("raw") or {}
print("raw_keys:", sorted(raw))
for k, v in raw.items():
    s = str(v)
    print(f"  {k}: {s[:70]}{'...' if len(s) > 70 else ''}")
