"""Keep the adopter panel near a running target and record the rate.

User target: 400-500 accounts running. This job (a) fills idle accounts onto the
rental when the panel is below target, and (b) appends one metrics line per run
so the rate is measurable rather than guessed.

Costs 1-2 ZeroFarm calls per run (overview + a move only when idle exists), so a
10-minute schedule is ~12 calls/hour — inside the budget.

    python farm_target.py --target 450
"""
import argparse
import json
import pathlib
import sys
import time

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import zerofarm_bridge as z  # noqa: E402

RATE = HERE / "zerofarm_rate.jsonl"
GAME = "adoptme"


def snapshot():
    ov = z.api("GET", "/overview")
    row = next((g for g in ov.get("perGame", []) if g.get("game") == GAME), {})
    return {
        "ts": time.time(),
        "running": row.get("running") or 0,
        "waiting": row.get("waiting") or 0,
        "issue": row.get("issue") or 0,
        "idle": row.get("idle") or 0,
        "tabs": row.get("tabs") or 0,
        "total": sum((row.get(k) or 0) for k in ("running", "waiting", "issue", "idle")),
    }


def previous():
    if not RATE.exists():
        return None
    try:
        lines = [l for l in RATE.read_text(encoding="utf-8").splitlines() if l.strip()]
        return json.loads(lines[-1]) if lines else None
    except Exception:
        return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--target", type=int, default=450)
    ap.add_argument("--floor", type=int, default=400)
    ap.add_argument("--fill", action="store_true", default=True)
    a = ap.parse_args()

    z.load_env()
    snap = snapshot()

    filled = 0
    if a.fill and snap["running"] < a.target and snap["idle"] > 0:
        rental = (z.os.environ.get("ZEROFARM_FILL_RENTAL", "") or "").strip()
        acc = z.server_accounts()
        idle_ids = [x["id"] for x in acc.values()
                    if x.get("status") == "idle" and x.get("rentalId") is None]
        room = max(0, snap["tabs"] - (snap["running"] + snap["waiting"] + snap["issue"]))
        take = idle_ids[:min(room, a.target - snap["running"])]
        if take:
            z.api("POST", "/accounts/move", json={"ids": take, "rentalId": rental})
            filled = len(take)

    prev = previous()
    rate = ""
    if prev:
        dt = max(1.0, (snap["ts"] - prev["ts"]) / 3600.0)
        dr = snap["running"] - prev["running"]
        rate = f" | d_running={dr:+d} ({(dr / dt):+.0f}/h)"

    with open(RATE, "a", encoding="utf-8") as fh:
        fh.write(json.dumps({**snap, "filled": filled}) + "\n")

    gap = max(0, a.floor - snap["running"])
    status = "ON TARGET" if snap["running"] >= a.floor else f"BELOW floor by {gap}"
    print(f"running {snap['running']}/{a.target} | idle {snap['idle']} | "
          f"issue {snap['issue']} | total {snap['total']} | tabs {snap['tabs']} | "
          f"filled {filled}{rate} | {status}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
