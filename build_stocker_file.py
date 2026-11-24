"""Build the ZeroFarm login file the Eldorado sender needs.

Output: C:\\Users\\ADMIN\\Desktop\\Eldorado Uploader\\zp env\\zerofarm-accounts-stocker.txt
Format: username:password:cookie   (freshest cookie = post-bypass when one exists)

Rules that matter:
  * ZERO ZeroFarm API calls. Sources are created.txt / bypass_result.txt on every
    host plus the local copies — SSH file reads, which cost nothing against the
    panel's rate limit.
  * Filtering to accounts that are actually on ZeroFarm uses a cached username
    list (zf_usernames_cache.json) written by build_accounts_db.py from the
    /accounts listing it already fetches. No extra requests.
  * Never print passwords or cookies — counts only.
"""
import json
import pathlib
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
PY = sys.executable
KEY = str(pathlib.Path.home() / ".ssh" / "win10new_ed25519")
OUT = pathlib.Path(r"C:/Users/ADMIN/Desktop/Eldorado Uploader/zp env/zerofarm-accounts-stocker.txt")
CACHE = HERE / "zf_usernames_cache.json"
HOSTS = ["win10-new"] + [f"Duy@192.168.184.{137 + i}" for i in range(1, 6)]

SSH = ["-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=no",
       "-o", "UserKnownHostsFile=/dev/null", "-o", "ConnectTimeout=8", "-i", KEY]


def parse(text, dst, key):
    for line in (text or "").splitlines():
        line = line.strip()
        if "_|WARNING:" not in line:
            continue
        parts = line.split(":", 2)
        if len(parts) != 3:
            continue
        user, pwd, cookie = parts
        rec = dst.setdefault(user, {"password": pwd})
        if not rec.get("password"):
            rec["password"] = pwd
        # bypass_result is the fresher cookie; never downgrade it
        if key == "bypass" or not rec.get("cookie"):
            rec["cookie"] = cookie


def read_host(host):
    """Both files in one SSH round trip."""
    cmd = ("cd C:\\px-signup; "
           "Write-Output '@@created'; Get-Content created.txt -ErrorAction SilentlyContinue; "
           "Write-Output '@@bypass'; Get-Content bypass_result.txt -ErrorAction SilentlyContinue")
    try:
        r = subprocess.run(["ssh"] + SSH + [host, cmd], capture_output=True, text=True, timeout=90)
        text = r.stdout or ""
    except Exception:
        return "", ""
    created, bypass, mode = [], [], "created"
    for line in text.replace("\r", "").splitlines():
        s = line.strip()
        if s == "@@created":
            mode = "created"
            continue
        if s == "@@bypass":
            mode = "bypass"
            continue
        (created if mode == "created" else bypass).append(s)
    return "\n".join(created), "\n".join(bypass)


def main():
    acc = {}
    for p in (HERE / "created.txt", HERE / "bypass_result.txt",
              pathlib.Path(r"C:/Users/ADMIN/Desktop/Signup/created.txt")):
        if p.exists():
            parse(p.read_text(encoding="utf-8", errors="replace"), acc,
                  "bypass" if "bypass" in p.name else "signup")

    for host in HOSTS:
        created, bypass = read_host(host)
        parse(created, acc, "signup")
        parse(bypass, acc, "bypass")

    on_zf = None
    if CACHE.exists():
        try:
            on_zf = set(json.loads(CACHE.read_text(encoding="utf-8")))
        except Exception:
            on_zf = None

    # Reserved trade-server accounts must never appear in the sale/login file.
    reserved = set()
    try:
        ts = pathlib.Path(r"C:/Users/ADMIN/Desktop/Eldorado Uploader/eldorado/trade_servers.json")
        if ts.exists():
            reserved = {r.get("username") for r in json.loads(ts.read_text(encoding="utf-8"))}
    except Exception:
        reserved = set()

    rows = []
    for user, rec in acc.items():
        if user in reserved:
            continue
        if on_zf is not None and user not in on_zf:
            continue
        pwd = rec.get("password") or ""
        cookie = rec.get("cookie") or ""
        if not pwd and not cookie:
            continue
        rows.append(f"{user}:{pwd}:{cookie}" if cookie else f"{user}:{pwd}")

    rows.sort()
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(rows) + ("\n" if rows else ""), encoding="utf-8")

    with_cookie = sum(1 for r in rows if r.count(":") >= 2 and r.split(":", 2)[2])
    print(f"stocker: {len(rows)} rows ({with_cookie} with cookie) of {len(acc)} known"
          + ("" if on_zf is not None else " [no ZF cache — unfiltered]"))


if __name__ == "__main__":
    main()
