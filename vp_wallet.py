"""Read-only: balance + plan catalog for VaultProxies."""
import json
import pathlib

import requests

BASE = "https://vaultproxies.net"
key = ""
for line in pathlib.Path("vaultproxies_key.txt").read_text(encoding="utf-8").splitlines():
    line = line.strip()
    if line.startswith("KEY="):
        key = line.split("=", 1)[1].strip()
        break
H = {"X-API-Key": key, "Content-Type": "application/json"}

for path in ("/api/customer/balance", "/api/customer/wallet", "/api/customer/me",
             "/api/customer/account", "/api/customer/plans", "/api/customer/products",
             "/api/customer/catalog", "/api/customer/orders", "/api/customer/invoices"):
    try:
        r = requests.get(BASE + path, headers=H, timeout=30)
        body = r.text[:400].replace("\n", " ")
        print(f"{path} -> {r.status_code}  {body}")
    except Exception as e:
        print(f"{path} -> {type(e).__name__}")
