"""Snapshot every username that currently exists in FarmSync, any folder/device.

The ZeroFarm importer must never add an account that lives in FarmSync: the
Eldorado pipeline moves senders ZeroFarm -> FarmSync, and re-importing them puts
the same account on two farms, where Roblox kicks one session with
"same account launched experience from different device".

Costs zero ZeroFarm calls (different API host). Run before every import tick so
the list is current.
"""
import json
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import bonevn_to_farmsync as bv  # noqa: E402

OUT = HERE / "farmsync_all.txt"


def main():
    try:
        d = bv.requests.get(f"{bv.FS}/api/self/accounts", headers=bv.FS_HDR, timeout=60).json()
    except Exception as e:
        print(f"farmsync membership: fetch failed ({type(e).__name__}) — keeping old list")
        return 0
    rows = d if isinstance(d, list) else (d.get("accounts") or d.get("data") or [])
    names = sorted({a.get("username") for a in rows if a.get("username")})
    OUT.write_text("\n".join(names) + ("\n" if names else ""), encoding="utf-8")
    print(f"farmsync membership: {len(names)} account(s)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
