"""Are the accounts we just produced actually signed in (session valid)?

Reads the newest N rows from created.txt (user:pass:cookie) and asks Roblox who
they are. 200 = live session, 401 = cookie dead/never valid.
"""
import collections
import sys
import urllib.error
import urllib.request

N = int(sys.argv[1]) if len(sys.argv) > 1 else 6
URL = "https://users.roblox.com/v1/users/authenticated"

rows = []
with open("created.txt", encoding="utf-8", errors="replace") as fh:
    for line in fh:
        line = line.strip()
        if line.count(":") >= 2:
            rows.append(line)

seen, picked = set(), []
for r in reversed(rows):
    u = r.split(":", 1)[0]
    if u in seen:
        continue
    seen.add(u)
    picked.append(r)
    if len(picked) >= N:
        break

ok = collections.Counter()
for r in picked:
    parts = r.split(":", 2)
    user, cookie = parts[0], parts[2]
    if cookie.startswith("_|"):
        pass
    req = urllib.request.Request(URL, headers={
        "Cookie": ".ROBLOSECURITY=" + cookie,
        "User-Agent": "Mozilla/5.0",
        "Accept": "application/json",
    })
    try:
        with urllib.request.urlopen(req, timeout=20) as resp:
            body = resp.read().decode("utf-8", "replace")
            print(f"{user}: 200 {body[:90]}")
            ok["live"] += 1
    except urllib.error.HTTPError as e:
        print(f"{user}: {e.code}")
        ok[f"http_{e.code}"] += 1
    except Exception as e:
        print(f"{user}: {type(e).__name__}")
        ok[type(e).__name__] += 1

print("summary:", dict(ok))
