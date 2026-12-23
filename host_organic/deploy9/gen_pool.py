"""gen_pool.py - build a big session-id pool for VaultProxies dc_unlim.

dc_unlim has no TTL token: the exit IP is pinned to -session-<id> until the
id changes (a plain username rotates every request).  So we mint N random but
deterministic ids from (account, seed, i) and write one proxy line per id.
Changing the seed (--refresh) gives a brand-new pool; that is the manual
refresh -- nothing rotates on a timer.

  python gen_pool.py                  # (re)write the pool for the current seed
  python gen_pool.py --refresh        # seed += 1 -> whole new pool
  python gen_pool.py --n 100000 --seed 3 --out proxies_wv2.txt

Template (host:port, account, password) is taken from the first data line of
the output file itself (falls back to proxies_wv2.txt when --out differs).
"""
import argparse
import hashlib
import os
import re
import time

HERE = os.path.dirname(os.path.abspath(__file__))
POOL = os.path.join(HERE, "proxies_wv2.txt")
SEED_FILE = os.path.join(HERE, "pool_seed.txt")


def read_template(path):
    for l in open(path, encoding="utf-8"):
        l = l.strip()
        if not l or l.startswith("#"):
            continue
        p = l.split(":")
        if len(p) == 4:
            host, port, user, pw = p
            m = re.match(r"^(.*)-session-", user)
            acct = m.group(1) if m else user
            return host, port, acct, pw
    raise SystemExit("no template line found in " + path)


def read_seed():
    p = os.path.join(HERE, "pool_seed.txt")
    if os.path.exists(p):
        try:
            return int(open(p).read().strip())
        except Exception:
            pass
    return 1


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--n", type=int, default=100000)
    ap.add_argument("--seed", type=int, default=None)
    ap.add_argument("--out", default=POOL)
    ap.add_argument("--refresh", action="store_true")
    a = ap.parse_args()

    out = os.path.abspath(a.out)
    if a.seed is not None:
        seed = a.seed
    elif a.refresh:
        seed = read_seed() + 1
    else:
        seed = read_seed()

    tmpl_path = out if os.path.exists(out) else POOL
    host, port, acct, pw = read_template(tmpl_path)

    seen = set()
    lines = []
    i = 0
    while len(lines) < a.n:
        sid = hashlib.md5(("%s|%d|%d" % (acct, seed, i)).encode()).hexdigest()[:10]
        i += 1
        if sid in seen:
            continue
        seen.add(sid)
        lines.append("%s:%s:%s-session-%s:%s" % (host, port, acct, sid, pw))
    if len(seen) != len(lines):
        raise SystemExit("duplicate session id")

    hdr = "# vaultproxies dc_unlim session pool seed=%d n=%d built=%s" % (
        seed, len(lines), time.strftime("%Y-%m-%d %H:%M:%S"))
    tmp = out + ".tmp"
    with open(tmp, "w", encoding="utf-8", newline="\n") as f:
        f.write(hdr + "\n")
        f.write("\n".join(lines) + "\n")
    os.replace(tmp, out)
    with open(SEED_FILE, "w") as f:
        f.write(str(seed))
    print("wrote %d lines -> %s (seed=%d, acct=%s...)" % (len(lines), out, seed, acct[:6]))


if __name__ == "__main__":
    main()
