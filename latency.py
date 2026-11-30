"""Success-latency distribution: how long a *successful* attempt takes, versus
how long a silent-submit failure sits before we give up."""
import json

rows = []
for ln in open("cdp_live.jsonl", encoding="utf-8", errors="replace"):
    try:
        rows.append(json.loads(ln))
    except Exception:
        pass
rows = rows[-3000:]


def pct(vals, q):
    if not vals:
        return 0.0
    return round(vals[min(len(vals) - 1, int(len(vals) * q))], 1)


ok = sorted(float(r.get("dur_s", 0)) for r in rows if r.get("kind") == "created")
na = sorted(float(r.get("dur_s", 0)) for r in rows if r.get("kind") == "no_answer")
px = sorted(float(r.get("dur_s", 0)) for r in rows if r.get("kind") == "px_hold")

print(f"created   n={len(ok):4d} p50={pct(ok,.5)} p90={pct(ok,.9)} p99={pct(ok,.99)} max={ok[-1] if ok else 0}")
print(f"no_answer n={len(na):4d} min={na[0] if na else 0} p50={pct(na,.5)} max={na[-1] if na else 0}")
print(f"px_hold   n={len(px):4d} min={px[0] if px else 0} p50={pct(px,.5)} max={px[-1] if px else 0}")
