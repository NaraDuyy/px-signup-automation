import base64, subprocess, sys, os, time

HOST = "ADMIN@100.115.116.16"
KEY = r"C:\Users\ADMIN\.ssh\dedicated_ed25519"
BASE = ["ssh", "-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=no",
        "-o", "UserKnownHostsFile=/dev/null", "-o", "ConnectTimeout=10", "-i", KEY, HOST]
SCRATCH = r"C:\Users\ADMIN\AppData\Local\hermes\cache\scratch"


def ps(script, timeout=400):
    enc = base64.b64encode(script.encode("utf-16-le")).decode()
    r = subprocess.run(BASE + ["powershell -NoProfile -EncodedCommand " + enc],
                       capture_output=True, text=True, timeout=timeout)
    out = "\n".join(l for l in r.stdout.splitlines()
                    if "post-quantum" not in l and "openssh.com" not in l and "store now" not in l)
    return out.strip()


def run(mode, wait=200, shots=(), tail=20):
    script = f"""
Remove-Item C:\\px-signup\\pxcycle.log,C:\\px-signup\\pxrun.out -Force -EA 0
Set-Content C:\\px-signup\\mode.txt '{mode}' -Encoding ASCII
schtasks /run /tn px_cycle | Out-Null
$ok = $false
for ($i = 0; $i -lt {wait // 3}; $i++) {{
  Start-Sleep -Seconds 3
  if ((Get-Content C:\\px-signup\\pxcycle.log -EA 0) -match '\\[{mode}\\] END') {{ $ok = $true; break }}
}}
Write-Output ('ended=' + $ok + ' waited=' + ($i*3) + 's')
Get-Content C:\\px-signup\\pxcycle.log -EA 0
Write-Output '--- out:'
Get-Content C:\\px-signup\\pxrun.out -EA 0 | Select-Object -Last 5
"""
    print(ps(script)[:1600])
    for s in shots:
        local = os.path.join(SCRATCH, s)
        subprocess.run(["scp", "-o", "StrictHostKeyChecking=no", "-o", "UserKnownHostsFile=/dev/null",
                        "-i", KEY, f"{HOST}:C:/px-signup/{s}", local],
                       capture_output=True, text=True, timeout=180)
        print("fetched", s, os.path.getsize(local) if os.path.exists(local) else "MISSING")


if __name__ == "__main__":
    mode = sys.argv[1]
    shots = sys.argv[2:]
    run(mode, shots=shots)
