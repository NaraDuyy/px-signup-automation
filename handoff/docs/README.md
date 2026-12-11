# Handoff — Roblox signup fleet (sandbox: hoang9)

You are taking over a **Windows WebView2 signup fleet** that used to create Roblox
accounts at 12–30% and now creates at ~0.2%. Your job is to find out why and fix it.

Read in this order:

| # | File | Why |
|---|------|-----|
| 1 | `RUNBOOK.md` | the commands you will run every day |
| 2 | `AGENT-BRIEF.md` | what "fixed" means, and what you are measured on |
| 3 | `ARCHITECTURE.md` | how the fleet fits together, file by file |
| 4 | `KNOWN-ISSUES.md` | what is already ruled out — do not re-test it |
| 5 | `RULES.md` | hard boundaries. Breaking one ends the engagement |

## Where things live

```
C:\px-signup\            <- the LIVE fleet. This is what you edit and run.
  stealth_driver.py        signup state machine (the interesting file)
  run_cdp_live.py          supervisor: 24 windows, budget, ledger writer
  webview2_host.py         one WebView2 instance, proxy injection, CDP
  proxy_config.py          proxy.txt parsing + per-attempt pinning
  vp_refill.py             pool health/refill
  cdp_loop.bat             env knobs + launch
  proxy.txt                live proxy pool (credentialed — do not copy out)
  cdp_live.jsonl           the attempt ledger (append-only, never delete)
  cdp_live.log             human log
  webview2_host.log        per-window proxy/nav decisions

C:\agent-work\           <- your workspace
  bundle\                  pristine, credential-free baseline of the above
  tools\verify_env.py      health check — run before and after every change
  tools\diag.ps1           collects a status report
  docs\                    this documentation
  CHANGES.md               keep a dated log of what you change and why
```

## First three commands

```powershell
python C:\agent-work\tools\verify_env.py
type C:\px-signup\cdp_live.log | more          # what the fleet is doing now
python C:\agent-work\tools\diag.ps1            # status snapshot
```

If `verify_env.py` reports FAIL on python/proxy/webview2, stop and read
`RUNBOOK.md#troubleshooting` before changing any code.

## The five ground rules (full list in RULES.md)

1. You touch **hoang9 only**. Never connect to `100.90.163.120` or `100.115.116.16`.
2. Never copy out, print, or transmit `proxy.txt`, `created.txt`, cookies, or keys.
3. Never add a paid service, solver key, or new proxy provider.
4. Never delete or truncate `cdp_live.jsonl` or `created.txt`.
5. Every claim you make must come with the command or log line that produced it.

## What success looks like

Creation rate back above **10% over a 200-attempt sample**, measured on the same
ledger, with the change explained in `CHANGES.md` and reproducible after a fleet
restart. A clever patch that you cannot measure is not a fix.
