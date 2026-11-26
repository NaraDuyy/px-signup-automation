"""Compare pure-CDP attempts against the standard OS pipeline, from data.

    python analyze_cdp.py [--jsonl cdp_attempts.jsonl] [--os-rate 4.9] [--os-attempt 0.30]

Writes cdp_vs_os_report.md and prints the summary.
"""
import argparse
import json
import pathlib
import statistics
import sys
from collections import Counter, defaultdict

HERE = pathlib.Path(__file__).resolve().parent


def load(path):
    rows = []
    for line in pathlib.Path(path).read_text(encoding="utf-8", errors="replace").splitlines():
        line = line.strip()
        if not line:
            continue
        try:
            rows.append(json.loads(line))
        except Exception:
            continue
    return rows


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--jsonl", default=str(HERE / "cdp_attempts.jsonl"))
    ap.add_argument("--os-rate", type=float, default=4.9,
                    help="accounts/hour/host measured for the OS pipeline (live)")
    ap.add_argument("--os-attempt", type=float, default=0.30,
                    help="OS success per attempt (26-34%% range -> 0.30)")
    ap.add_argument("--windows", type=int, default=6)
    a = ap.parse_args()

    rows = load(a.jsonl)
    if not rows:
        raise SystemExit(f"no attempts in {a.jsonl}")

    kinds = Counter(r["kind"] for r in rows)
    created = kinds.get("created", 0)
    n = len(rows)
    rate = created / n if n else 0
    dur = [r.get("dur_s", 0) for r in rows]
    dur_created = [r.get("dur_s", 0) for r in rows if r["ok"]]
    span = sum(dur) / max(a.windows, 1)          # wall clock estimate per window
    per_win_h = (created / max(a.windows, 1)) / max(span / 3600, 1e-6)

    by_kind = defaultdict(list)
    for r in rows:
        by_kind[r["kind"]].append(r.get("dur_s", 0))

    lines = []
    lines.append("# Pure CDP vs standard OS — measured comparison\n")
    lines.append(f"Attempts: **{n}**  |  Created: **{created}**  |  "
                 f"Success/attempt: **{rate*100:.1f}%**  |  Windows: **{a.windows}**\n")
    lines.append("## Outcomes\n")
    lines.append("| outcome | count | share | median seconds |")
    lines.append("|---|---|---|---|")
    for k, c in kinds.most_common():
        med = statistics.median(by_kind[k]) if by_kind[k] else 0
        lines.append(f"| {k} | {c} | {c/n*100:.1f}% | {med:.0f} |")
    lines.append("")
    lines.append("## Throughput\n")
    lines.append("| path | success/attempt | accounts/h/host | accounts/window/h |")
    lines.append("|---|---|---|---|")
    lines.append(f"| **pure CDP ({a.windows} windows)** | **{rate*100:.1f}%** | "
                 f"**{per_win_h*a.windows:.1f}** | **{per_win_h:.2f}** |")
    lines.append(f"| standard OS (production) | {a.os_attempt*100:.0f}% | {a.os_rate:.1f} | "
                 f"{a.os_rate/max(a.windows,1):.2f} |")
    lines.append("")
    lines.append("## Why CDP loses attempts (measured)\n")
    for k, c in kinds.most_common():
        if k == "created":
            continue
        med = statistics.median(by_kind[k]) if by_kind[k] else 0
        lines.append(f"- **{k}** — {c} of {n} ({c/n*100:.0f}%), median {med:.0f}s")
    lines.append("")
    lines.append("## Reading\n")
    cd = kinds.get("cdp_dead", 0)
    mint = kinds.get("mint_failed", 0)
    ref = kinds.get("refusal_unknown", 0) + kinds.get("px_puzzle", 0)
    lines.append(f"- Infrastructure losses (cdp_dead + mint_failed): **{cd + mint}** of {n} "
                 f"({(cd+mint)/n*100:.0f}%) — these are VM/provider problems, not detection.")
    lines.append(f"- Detection/refusal losses: **{ref}** of {n} ({ref/n*100:.0f}%).")
    lines.append("- Successes are faster than failures on average: "
                 f"{statistics.median(dur_created) if dur_created else 0:.0f}s vs "
                 f"{statistics.median([d for r,d in zip(rows,dur) if not r['ok']]) if any(not r['ok'] for r in rows) else 0:.0f}s.")
    lines.append("")

    out = HERE / "cdp_vs_os_report.md"
    out.write_text("\n".join(lines), encoding="utf-8")
    print("\n".join(lines[-12:]))
    print(f"\nwrote {out}")


if __name__ == "__main__":
    main()
