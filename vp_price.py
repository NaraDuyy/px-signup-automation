"""Pricing for the datacenter unlimited plan + what it cost last time."""
import json
import pathlib

import requests

BASE = "https://vaultproxies.net"
key = ""
for line in pathlib.Path("vaultproxies_key.txt").read_text(encoding="utf-8").splitlines():
    if line.strip().startswith("KEY="):
        key = line.strip().split("=", 1)[1].strip()
        break
H = {"X-API-Key": key, "Content-Type": "application/json"}

plans = requests.get(BASE + "/api/customer/plans", headers=H, timeout=30).json()
for c in plans.get("categories", []):
    k = (c.get("key") or "").lower()
    if "dc" in k or "unlim" in k or "data" in k:
        print(f"plan {c.get('key'):14s} {c.get('display_name','')!r} "
              f"pricing={c.get('pricing_type')} price_cents={c.get('price_per_unit_cents')} "
              f"unit={c.get('unit')} min={c.get('min_units')} max={c.get('max_units')}")

inv = requests.get(BASE + "/api/customer/invoices", headers=H, timeout=30).json()
for i in inv.get("invoices", [])[:6]:
    print(f"invoice {i.get('id')} {i.get('created_at','')[:16]} cents={i.get('amount_cents')} "
          f"status={i.get('status')} service={i.get('service_id')}")
