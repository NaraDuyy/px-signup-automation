"""Build a searchable account database from every source we have.

Merges, by username:
  - created.txt        (signup cookie + password)  local + VPS + Signup clone
  - bypass_result.txt  (post-bypass, live cookie)  local + VPS
  - created_at.jsonl   (birth time)
  - bypass_at.jsonl    (when the cookie was globalized)
  - ZeroFarm API       (folder, status, rental)

Writes to the target folder:
  accounts_db.jsonl   one JSON object per account (full detail)
  accounts_db.csv     flat table for quick grep/Excel
  README.md           schema + example queries

The files contain credentials. Keep them off git and off chat.
"""
import json
import pathlib
import subprocess

import requests

PROJ = pathlib.Path(r"C:\Users\ADMIN\Desktop\roblox-account-checker")
OUT = pathlib.Path(r"C:\Users\ADMIN\Desktop\Eldorado Uploader\zp env")
SSH = "win10-new"
REMOTE = r"C:\px-signup"


def parse_cookie_file(text, source):
    rows = {}
    for line in text.splitlines():
        line = line.strip()
        if "_|WARNING:" not in line:
            continue
        parts = line.split(":", 2)
        if len(parts) != 3:
            continue
        user, pwd, cookie = parts
        rows[user] = {"user": user, "password": pwd, "cookie": cookie, "source": source}
    return rows


def parse_jsonl(text):
    rows = {}
    for line in text.splitlines():
        try:
            d = json.loads(line)
            rows[d["user"]] = float(d["ts"])
        except Exception:
            continue
    return rows


def read_local(name):
    p = PROJ / name
    return p.read_text(encoding="utf-8", errors="replace") if p.exists() else ""


def read_remote(name):
    cmd = ["ssh", "-o", "BatchMode=yes", SSH, f"type {REMOTE}\\{name}"]
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=120)
        out = r.stdout or ""
        # strip the ssh banner noise
        return "\n".join(l for l in out.splitlines()
                         if not any(k in l for k in ("post-quantum", "store now",
                                                     "may need to be upgraded",
                                                     "openssh.com")))
    except Exception:
        return ""


def zerofarm_accounts():
    env = {}
    p = PROJ / ".env"
    if p.exists():
        for line in p.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, _, v = line.partition("=")
                env[k.strip()] = v.strip()
    if not env.get("ZEROFARM_API_KEY"):
        return {}
    H = {"Authorization": "Bearer " + env["ZEROFARM_API_KEY"]}
    B = env.get("ZEROFARM_BASE_URL", "https://farm.zeropoint.to/api/v1")
    out, page = {}, 1
    while True:
        d = requests.get(B + "/accounts", headers=H,
                         params={"pageSize": 100, "page": page}, timeout=60).json()
        for a in d.get("accounts") or []:
            out[a["username"]] = a
        if page * 100 >= (d.get("total") or 0) or not d.get("accounts"):
            break
        page += 1
    return out


def main():
    accounts = {}

    def merge(rows, key):
        for user, row in rows.items():
            rec = accounts.setdefault(user, {"username": user})
            if key == "signup":
                rec.setdefault("password", row["password"])
                rec["cookie_signup"] = row["cookie"]
                rec.setdefault("sources", []).append(row["source"])
            else:
                rec.setdefault("password", row["password"])
                rec["cookie_bypass"] = row["cookie"]
                rec.setdefault("sources", []).append(row["source"])

    for src, text in (("local", read_local("created.txt")),
                      ("vps", read_remote("created.txt")),
                      ("signup-clone", (pathlib.Path(r"C:\Users\ADMIN\Desktop\Signup\created.txt")
                                        .read_text(encoding="utf-8", errors="replace")
                                        if pathlib.Path(r"C:\Users\ADMIN\Desktop\Signup\created.txt").exists()
                                        else ""))):
        if text:
            merge(parse_cookie_file(text, src), "signup")

    for src, text in (("local-bypass", read_local("bypass_result.txt")),
                      ("vps-bypass", read_remote("bypass_result.txt"))):
        if text:
            merge(parse_cookie_file(text, src), "bypass")

    born = {}
    born.update(parse_jsonl(read_local("created_at.jsonl")))
    born.update(parse_jsonl(read_remote("created_at.jsonl")))
    byp = {}
    byp.update(parse_jsonl(read_local("bypass_at.jsonl")))
    byp.update(parse_jsonl(read_remote("bypass_at.jsonl")))

    zf = zerofarm_accounts()

    for user, rec in accounts.items():
        rec["created_at"] = born.get(user)
        rec["bypass_at"] = byp.get(user)
        z = zf.get(user)
        if z:
            rec["zerofarm"] = {"status": z.get("status"), "folderId": z.get("folderId"),
                               "rentalId": z.get("rentalId")}
        rec["has_live_cookie"] = bool(rec.get("cookie_bypass") or rec.get("cookie_signup"))
        rec["cookie"] = rec.get("cookie_bypass") or rec.get("cookie_signup")

    OUT.mkdir(parents=True, exist_ok=True)
    rows = sorted(accounts.values(), key=lambda r: r["username"].lower())

    with open(OUT / "accounts_db.jsonl", "w", encoding="utf-8") as f:
        for r in rows:
            f.write(json.dumps(r, ensure_ascii=False) + "\n")

    cols = ["username", "password", "cookie", "cookie_signup", "cookie_bypass",
            "created_at", "bypass_at", "has_live_cookie"]
    with open(OUT / "accounts_db.csv", "w", encoding="utf-8", newline="") as f:
        import csv
        w = csv.writer(f)
        w.writerow(cols + ["zerofarm_status"])
        for r in rows:
            w.writerow([r.get(c, "") if not isinstance(r.get(c), float)
                        else time_str(r.get(c)) for c in cols]
                       + [(r.get("zerofarm") or {}).get("status", "")])

    status_counts = {}
    for r in rows:
        s = (r.get("zerofarm") or {}).get("status", "not-imported")
        status_counts[s] = status_counts.get(s, 0) + 1

    # the plain, import-ready list the other agent searches: user:pass:cookie
    lines = []
    for r in rows:
        if r.get("cookie"):
            lines.append(f"{r['username']}:{r.get('password', '')}:{r['cookie']}")
    (OUT / "zerofarm-accounts.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")

    (OUT / "README.md").write_text(f"""# Account database

Built {__import__('datetime').datetime.now():%Y-%m-%d %H:%M} from created.txt,
bypass_result.txt (local + VPS) and the ZeroFarm API.

- `accounts_db.jsonl` — one object per account: username, password,
  cookie (live: bypass if present, else signup), cookie_signup, cookie_bypass,
  created_at / bypass_at (unix), zerofarm{{status,folderId,rentalId}}, sources
- `accounts_db.csv` — same flat, for grep/Excel

Totals: **{len(rows)} accounts** — {json.dumps(status_counts)}

Example queries:

```bash
grep -i "orca" accounts_db.csv
python -c "import json;[print(r['username'], r['cookie'][:24]) for r in map(json.loads, open('accounts_db.jsonl')) if (r.get('zerofarm') or {{}}).get('status')=='running']"
```
""", encoding="utf-8")
    print(f"wrote {len(rows)} accounts -> {OUT}")
    print("status:", status_counts)


def time_str(ts):
    import datetime
    return datetime.datetime.fromtimestamp(ts).strftime("%Y-%m-%d %H:%M") if ts else ""


if __name__ == "__main__":
    main()
