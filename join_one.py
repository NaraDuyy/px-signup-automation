"""Join one account from the test set with its own fresh proxy exit.

Writes acct.txt, builds the proxy URL from a proxy_live.txt line, then runs
launch_local.py (ticket -> roblox-player:// -> client) and reports what the
client log says. Never prints the cookie or the ticket.
"""
import os
import pathlib
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
TEST = pathlib.Path(r"C:\Users\ADMIN\Desktop\Eldorado Uploader\eldorado"
                    r"\captcha_v2_accounts_2026_11_28.txt")
PY = sys.executable


def proxy_url(line):
    parts = line.split(":")
    h, p, u, pw = parts[0], parts[1], parts[2], ":".join(parts[3:])
    from urllib.parse import quote
    return "http://%s:%s@%s:%s" % (quote(u, safe=""), quote(pw, safe=""), h, p)


idx = int(sys.argv[1]) if len(sys.argv) > 1 else 0
place = sys.argv[2] if len(sys.argv) > 2 else "920587237"

lines = [l.strip() for l in TEST.read_text(encoding="utf-8", errors="replace").splitlines() if l.strip()]
acct = lines[idx].split(":", 2)
if len(acct) != 3:
    raise SystemExit("bad account line")
(HERE / "acct.txt").write_text(":".join(acct), encoding="utf-8")
print("account:", acct[0], "| place:", place)

pl = [l.strip() for l in (HERE / "proxy_live.txt").read_text(encoding="utf-8").splitlines() if l.strip()]
env = dict(os.environ)
env["ACCT_FILE"] = str(HERE / "acct.txt")
if pl:
    env["PROXY"] = proxy_url(pl[idx % len(pl)])
    print("proxy: fresh session", idx % len(pl))
r = subprocess.run([PY, "-u", "launch_local.py", place], cwd=str(HERE),
                   env=env, capture_output=True, text=True, timeout=300)
print(r.stdout[-2500:])
if r.stderr.strip():
    print("stderr:", r.stderr[-400:])
