# Runbook

All commands run **on hoang9**, in PowerShell. `py` is
`C:\Program Files\Python313\python.exe`.

## Status

```powershell
python C:\agent-work\tools\verify_env.py          # 12-line health check
Get-Content C:\px-signup\cdp_live.log -Tail 20    # what the fleet is doing
powershell C:\agent-work\tools\diag.ps1           # full snapshot -> diag.txt
```

`cdp_live.log` line format:

```
w13: refusal 45.1s US/df9x0vowgz/95.134.98.165
     ^kind   ^dur  ^country/^session/^exit IP
```

## Start / stop / restart

```powershell
# hard restart (clears stale python + msedgewebview2, then starts the service)
powershell C:\px-signup\restart_clean.ps1

# stop everything
schtasks /end /tn WinCacheSvc
Get-Process python, msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force
```

The fleet only runs inside the console session — the scheduled task `WinCacheSvc`
is what makes WebView2 able to start. Launching `run_cdp_live.py` from an SSH shell
will fail to create windows.

## Proxy pool

```powershell
# how many lines, and do they answer?
(Get-Content C:\px-signup\proxy.txt | Where-Object { $_.Trim() }).Count
py C:\px-signup\vp_refill.py 300 600     # target lines, session life seconds
```

Never hand-edit `proxy.txt`. Never print its lines into chat, a file, or a report —
report counts and exit IPs only.

## Measure a change

```powershell
# 1. note where you are in the ledger
(Get-Content C:\px-signup\cdp_live.jsonl).Count

# 2. apply the change, restart, wait for ~200 attempts (about 9 minutes at 24 windows)
# 3. count the sample by kind
$lines = Get-Content C:\px-signup\cdp_live.jsonl | Select-Object -Skip <N>
$lines | ForEach-Object { ($_ | ConvertFrom-Json).kind } | Group-Object | Sort-Object Count -Descending
```

Rate = `created / (created + refusal + hold)`. A sample under 100 attempts is
noise; do not quote it.

## Revert

```powershell
# see what you changed against the handover baseline
cd C:\agent-work
foreach ($f in Get-ChildItem C:\px-signup\*.py) {
  $b = Join-Path C:\agent-work\bundle $f.Name
  if (Test-Path $b) { $d = Compare-Object (Get-Content $f.FullName) (Get-Content $b); if ($d) { "DIFF " + $f.Name } }
}
# restore one file from baseline
Copy-Item C:\agent-work\bundle\stealth_driver.py C:\px-signup\stealth_driver.py -Force
powershell C:\px-signup\restart_clean.ps1
```

## Troubleshooting

| symptom | first things to check |
|---|---|
| `verify_env.py`: proxy 0 lines | `vp_refill.py` ran with dead credentials, or its geo check failed. See KNOWN-ISSUES ISSUE-2 |
| no attempts appearing | task running? `schtasks /query /tn WinCacheSvc`; `Get-Process msedgewebview2`; `cdp_live.log` tail |
| windows never boot | stale python holding the profile lock -> `restart_clean.ps1`; check `CDP_BOOT_DEADLINE` |
| everything times out at 30 s | dead `HTTP_PROXY` env var (ISSUE-3) — use `trust_env = False` |
| `host_gone` storms | the WebView2 process died; boot deadline too short for this CPU load |
| creation 0 but attempts normal | that is ISSUE-1. Read KNOWN-ISSUES before changing code |

## Reporting back

Write `C:\agent-work\REPORT.md`:

1. root cause, with the single piece of evidence that proves it
2. the change (diff summary), and what you measured before/after
3. sample size, window, and rate — quoted from the ledger
4. anything you could not verify, stated plainly
