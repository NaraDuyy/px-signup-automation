"""Build zerofarm_skip.txt from the bypass-era cohort.

Accounts whose cookie went through bonevn `bypasscookie` face-lock at ~80 % on
join (measured repeatedly), so importing them only fills the farm's `issue`
bucket. This writes their usernames to zerofarm_skip.txt, which
zerofarm_bridge.read_created() drops from every ZeroFarm import.

Run once per host after a bypass era ends; new bypasses (revive/getcookie) add
their own lines, so re-run it whenever bypass_result.txt grows.
"""
import pathlib

HERE = pathlib.Path(__file__).resolve().parent
src = HERE / "bypass_result.txt"
out = HERE / "zerofarm_skip.txt"

names = []
if src.exists():
    for line in src.read_text(encoding="utf-8", errors="replace").splitlines():
        line = line.strip()
        if "_|WARNING:" in line:
            names.append(line.split(":", 1)[0])

seen = set()
uniq = [n for n in names if not (n in seen or seen.add(n))]
out.write_text("\n".join(uniq) + ("\n" if uniq else ""), encoding="utf-8")
print(f"skip list: {len(uniq)} bypass-era account(s)")
