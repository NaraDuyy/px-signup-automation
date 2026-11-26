"""Join gate cycle for the fleet.

For every signup host:
  1. pull created.txt + bypass_result.txt (cookies, never printed),
  2. keep only accounts that have not been verified yet,
  3. run join_verify.py locally (one launch each, Captcha V2 hold),
  4. push join_pass.txt back so zerofarm_bridge imports ONLY those.

Hosts import nothing until ZEROFARM_REQUIRE_JOIN=1 is set in their .env, and
the bridge then filters read_created() against join_pass.txt (fail-closed).
"""
import pathlib
import subprocess
import sys

HERE = pathlib.Path(r"C:/Users/ADMIN/Desktop/roblox-account-checker")
KEY = str(pathlib.Path.home() / ".ssh/win10new_ed25519")
HOSTS = ["192.168.184.137", "192.168.184.138", "192.168.184.139", "192.168.184.140",
         "192.168.184.141", "192.168.184.142", "192.168.184.143"]
SSH = ["ssh", "-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=no",
       "-o", "UserKnownHostsFile=/dev/null", "-o", "ConnectTimeout=15",
       "-i", KEY]
SCP = ["scp", "-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=no",
       "-o", "UserKnownHostsFile=/dev/null", "-o", "ConnectTimeout=15", "-i", KEY]
PASS = HERE / "join_pass.txt"
FAIL = HERE / "join_fail.txt"


def run(cmd, timeout=120):
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
    return r.stdout if r.returncode == 0 else ""


def known():
    s = set()
    for p in (PASS, FAIL):
        if p.exists():
            for l in p.read_text(encoding="utf-8", errors="replace").splitlines():
                if l.strip():
                    s.add(l.split(":", 1)[0].split("\t")[0].strip())
    return s


def fetch(host):
    """Return {user: line} and the set of users that have a globalized cookie.

    created.txt is read FIRST and bypass_result.txt SECOND so the globalized
    (fresh) cookie wins: the raw signup cookie in created.txt is 401 by the time
    it is imported.
    """
    out = run(SSH + [f"Duy@{host}",
                     "Get-Content C:/px-signup/bypass_result.txt -Tail 200 -ErrorAction SilentlyContinue"],
              timeout=180)
    rows, byp = {}, set()
    seen_first = set()
    for line in out.splitlines():
        line = line.strip()
        if "_|WARNING:" not in line or line.count(":") < 2:
            continue
        user = line.split(":", 1)[0]
        if user in seen_first:
            byp.add(user)          # second occurrence = bypass_result line
        seen_first.add(user)
        rows[user] = line
    return rows, byp


def main():
    limit = int(sys.argv[1]) if len(sys.argv) > 1 else 20
    done = known()
    pool, globalized = {}, set()
    for h in HOSTS:
        if not h.startswith("192.168.184."):
            continue
        rows, byp = fetch(h)
        if rows:
            print(f"{h}: {len(rows)} accounts ({len(byp)} globalized)")
        for u, line in rows.items():
            if u not in done:
                pool[u] = line
                if u in byp:
                    globalized.add(u)
    # Globalized accounts carry a live cookie; raw ones are almost always 401.
    ordered = [u for u in pool if u in globalized] + [u for u in pool if u not in globalized]
    pending = [pool[u] for u in ordered[:limit]]
    print(f"pending after dedupe: {len(pool)} | testing: {len(pending)}")
    if not pending:
        print("nothing to verify")
        return
    (HERE / "pending.txt").write_text("\n".join(pending), encoding="utf-8")
    r = subprocess.run([sys.executable, "-u", str(HERE / "join_verify.py"), str(HERE / "pending.txt")],
                       text=True)
    print(f"verify exit: {r.returncode}")
    if PASS.exists():
        n = len([l for l in PASS.read_text(encoding="utf-8").splitlines() if l.strip()])
        print(f"join_pass.txt now {n} accounts")
        for h in HOSTS:
            target = h
            out = subprocess.run(SCP + [str(PASS), f"Duy@{target}:C:/px-signup/join_pass.txt"],
                                 capture_output=True, text=True)
            print(f"  push {target}: {'ok' if out.returncode == 0 else 'fail'}")


if __name__ == "__main__":
    main()
