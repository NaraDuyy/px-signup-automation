"""Apply the confirmed Nettify country list: env -> pool rebuild -> verify.

Only NETTIFY_COUNTRIES and the proxy pool are touched. The keeper is invoked with
the SAME arguments it already runs with (--want 12 --max-new 16 --ttl 120
--budget-s 480); only --countries changes.
"""
import concurrent.futures as cf
import pathlib
import subprocess
import sys
import time

HERE = pathlib.Path(__file__).resolve().parent
KEY = str(pathlib.Path.home() / ".ssh" / "win10new_ed25519")
HOSTS = ["win10-new"] + [f"Duy@192.168.184.{137 + i}" for i in range(1, 11)]
SSH = ["-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=no",
       "-o", "UserKnownHostsFile=/dev/null", "-o", "ConnectTimeout=15", "-i", KEY]
COUNTRIES = (HERE / "nettify_confirmed_countries.txt").read_text(encoding="utf-8").strip()
N = len(COUNTRIES.split(","))


def run(host, cmd, timeout=180):
    r = subprocess.run(["ssh"] + SSH + [host, cmd], capture_output=True, text=True, timeout=timeout)
    out = (r.stdout or "").replace("\r", "")
    lines = [l for l in out.splitlines()
             if not any(s in l for s in ("post-quantum", "store now", "may need", "openssh"))]
    return "\n".join(lines).strip()


def apply_host(host):
    # 1. env only
    cmd = ("cd C:\\px-signup; "
           "$c=Get-Content .env; "
           "if ($c -match '^NETTIFY_COUNTRIES=') { $c = $c -replace '^NETTIFY_COUNTRIES=.*','NETTIFY_COUNTRIES="
           + COUNTRIES + "' } else { $c += 'NETTIFY_COUNTRIES=" + COUNTRIES + "' }; "
           "$c | Set-Content .env; "
           "'env_set=' + ((Get-Content .env|Select-String '^NETTIFY_COUNTRIES=').Line -replace '.*=','').Split(',').Count")
    env_out = run(host, cmd, timeout=240)

    # 2. rebuild the pool from the new list, keeper args unchanged
    rebuild = ("cd C:\\px-signup; & 'C:\\Program Files\\Python313\\python.exe' proxy_keeper.py "
               "--want 12 --max-new 16 --ttl 120 --budget-s 480 --countries " + COUNTRIES +
               " 2>&1 | Select-Object -Last 1")
    run(host, rebuild, timeout=900)

    # 3. verify pool + distinct countries in it
    verify = ("cd C:\\px-signup; $l=Get-Content proxy.txt -ErrorAction SilentlyContinue; "
              "$cc=$l | ForEach-Object { if ($_ -match 'country-([A-Za-z]+)') { $matches[1].ToUpper() } }; "
              "'env_countries=' + ((Get-Content .env|Select-String '^NETTIFY_COUNTRIES=').Line -replace '.*=','').Split(',').Count + "
              "' pool=' + ($l|Measure-Object).Count + "
              "' pool_countries=' + (($cc | Sort-Object -Unique).Count)")
    return host, env_out, run(host, verify, timeout=180)


def main():
    t0 = time.time()
    results, last_env = [], None
    with cf.ThreadPoolExecutor(max_workers=4) as ex:
        futs = {ex.submit(apply_host, h): h for h in HOSTS}
        for f in cf.as_completed(futs):
            host = futs[f]
            try:
                results.append(f.result())
                last_env = time.strftime("%H:%M")
            except Exception as e:
                results.append((host, "ERR", type(e).__name__))
    print(f"CONFIRMED_LIST={N} countries")
    for host, env_out, verify in sorted(results, key=lambda r: r[0]):
        print(f"{host.split('@')[-1]:22} {env_out} | {verify}")
    print(f"CUTOVER_LAST_HOST_ENV_WRITE={last_env}  ELAPSED={int(time.time()-t0)}s")
    return 0


if __name__ == "__main__":
    sys.exit(main())
