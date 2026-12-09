"""Shape of a refusal: which attempt behaviours correlate with it.

Reads cdp_live.jsonl and buckets refusal rate by
  - attempts seen on the same exit address inside 15 min / 60 min
  - attempt duration
  - hour
  - whether the session id had been used before
No addresses or usernames are printed.
"""
import collections
import json
import time

rows = []
with open("cdp_live.jsonl", errors="ignore") as fh:
    for ln in fh:
        try:
            r = json.loads(ln)
        except Exception:
            continue
        if r.get("ts"):
            rows.append(r)
rows.sort(key=lambda r: r["ts"])
print("rows:", len(rows))

KINDS = ("created", "refusal", "px_hold", "other", "host_gone", "cdp_dead")


def kind(r):
    if r.get("ok"):
        return "created"
    return r.get("kind") or "?"


# ---- exit address reuse -----------------------------------------------------
by_ip = collections.defaultdict(list)
for r in rows:
    ip = r.get("ip") or ""
    if ip:
        by_ip[ip].append(r["ts"])

reuse15 = []
reuse60 = []
for r in rows:
    ip, ts = r.get("ip") or "", r["ts"]
    if not ip:
        reuse15.append(None)
        reuse60.append(None)
        continue
    stamps = by_ip[ip]
    reuse15.append(sum(1 for t in stamps if 0 <= ts - t <= 900))
    reuse60.append(sum(1 for t in stamps if 0 <= ts - t <= 3600))


def table(name, keys, kf):
    buckets = collections.defaultdict(lambda: collections.Counter())
    for r, k in zip(rows, keys):
        if k is None:
            continue
        buckets[k][kind(r)] += 1
    print(f"\n{name}")
    for k in sorted(buckets):
        c = buckets[k]
        n = sum(c.values())
        ref = c["refusal"] / n * 100
        print(f"  {str(k):>10}  n={n:<6} refusal={ref:5.1f}%  created={c['created']:<4} "
              f"px_hold={c['px_hold']:<4} other={c['other']:<4}")


table("attempts on the same exit within 15 min (this attempt included)",
      [r if r else None for r in reuse15],
      lambda v: min(v, 6) if v else None)
table("attempts on the same exit within 60 min", [r for r in reuse60],
      lambda v: min(v // 2 * 2, 12))


def dur_bucket(r):
    d = r.get("dur_s")
    if not d:
        return None
    return int(d // 10 * 10)


table("duration bucket (s)", [dur_bucket(r) for r in rows], lambda v: v)

hour = collections.defaultdict(collections.Counter)
for r in rows:
    hour[time.strftime("%m-%d %H", time.localtime(r["ts"]))][kind(r)] += 1
print("\nby hour (last 8)")
for h in sorted(hour)[-8:]:
    c = hour[h]
    n = sum(c.values())
    print(f"  {h}  n={n:<6} refusal={c['refusal']/n*100:5.1f}% created={c['created']:<4} "
          f"px_hold={c['px_hold']:<5} other={c['other']:<5} host_gone={c['host_gone']}")

# ---- sessions ---------------------------------------------------------------
sess = collections.Counter(r.get("sess") or "" for r in rows)
multi = sum(1 for v in sess.values() if v > 1)
print(f"\nsessions: {len(sess)} distinct, {multi} used more than once, "
      f"max reuse={max(sess.values()) if sess else 0}")

# ---- refusals vs created, last 30 min ---------------------------------------
cut = time.time() - 1800
recent = [r for r in rows if r["ts"] > cut]
c = collections.Counter(kind(r) for r in recent)
n = sum(c.values()) or 1
print(f"\nlast 30 min: n={sum(c.values())} " +
      " ".join(f"{k}={v}({v/n*100:.0f}%)" for k, v in c.most_common()))
