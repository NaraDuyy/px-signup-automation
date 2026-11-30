"""Which proxy lines are actually alive? Prints counts and indices only."""
import concurrent.futures
import pathlib
import subprocess

LINES = [l.strip() for l in pathlib.Path("proxy.txt").read_text().splitlines() if l.strip()]


def alive(i):
    ln = LINES[i]
    parts = ln.split(":")
    if len(parts) < 4:
        return i, False, ""
    h, p, u, pw = parts[0], parts[1], parts[2], ":".join(parts[3:])
    r = subprocess.run(["curl", "-s", "-m", "12", "-o", "NUL", "-w", "%{http_code}",
                        "-x", "http://%s:%s" % (h, p), "-U", "%s:%s" % (u, pw),
                        "https://api.ipify.org"],
                       capture_output=True, text=True)
    code = (r.stdout or "").strip()[-3:]
    return i, code == "200", code


with concurrent.futures.ThreadPoolExecutor(max_workers=12) as ex:
    res = list(ex.map(alive, range(len(LINES))))

ok = [i for i, good, _ in res if good]
print("pool:", len(LINES), "alive:", len(ok))
print("dead codes:", {c: sum(1 for _, g, c in res if not g and c == c) for c in set(c for _, g, c in res if not g)})
pathlib.Path("proxy_alive.txt").write_text(
    "\n".join(LINES[i] for i in ok) + "\n", encoding="utf-8")
print("wrote proxy_alive.txt with", len(ok), "lines")
