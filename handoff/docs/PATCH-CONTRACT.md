# Patch contract — how a change gets onto hoang9 without you logging in

You have no network path in and we are not opening one. So the loop is:
**you write a script, the operator reviews it, runs it once, and pastes the report
back.** That is the whole channel. Treat every line you write as if it runs on a
machine you cannot see, because it does.

## Delivery

- One file: `apply.ps1`. Paste it in chat, or as a fenced block split in two if it
  is long. Nothing else — no binaries, no downloads.
- The operator will **read it before running it**. A script that fetches anything,
  contacts a host we did not name, or deletes outside its own backup directory
  does not get run.
- Put your own sha256 of the file in the first line of output so we can confirm
  what ran is what you wrote.

## It must do, in this order

1. **Refuse to run twice.** If `C:\agent-work\apply.log` already records a run,
   exit unless `-Force` is passed.
2. **Back up** every file it will touch to `C:\px-signup\backup-<yyyyMMdd-HHmmss>\`
   and print the path. Nothing is overwritten without a copy.
3. **Record the ledger offset before any change**: `(Get-Content cdp_live.jsonl).Count`
   — the sample is everything after that line.
4. **Apply the patch** with before/after sha256 per file.
5. **Restart** with `schtasks /end /tn WinCacheSvc` then
   `powershell C:\px-signup\restart_clean.ps1`.
6. **Wait for the sample**: poll the ledger until `attempts >= 200` in the slice or
   45 minutes pass, whichever is first. Do not fabricate a sample size.
7. **Emit the report block below**, `Out-File` to `C:\agent-work\report.txt` and
   also print it.

## It must not

| forbidden | why |
|---|---|
| read, print, copy, or hash the *contents* of `proxy.txt` or `created.txt` | credential vault and pool. Counts of lines are fine, contents are not |
| delete, truncate, rename or rewrite `cdp_live.jsonl` or `created.txt` | append-only evidence |
| fetch anything from the network (no `Invoke-WebRequest`, no `iwr`, no `curl`, no `git`, no `pip`) | you cannot reach the outside from here and must not try |
| contact any host other than `*.roblox.com` and the pool gateway | the sandbox egress is filtered; attempts are logged |
| change `PX_NO_MINT`, solver settings, or add spend of any kind | no budget for it |
| touch `100.90.163.120` (operator) or `100.115.116.16` (hoang10) | contract ban; both are watched |
| wipe profile directories or edit `proxy.txt` | owned by the fleet / `vp_refill.py` |
| auto-revert on a noisy sample | 200 attempts is the floor; the operator decides on revert |

If your patch needs a new dependency, do not install it — say so in the report and
stop. The box has python 3.13 with pythonnet, requests and websocket-client, and
nothing else will be added.

## Report format — exactly this block

```
--- REPORT ---
script_sha256:   <sha256 of apply.ps1>
window:          <yyyy-mm-dd HH:MM:SS> .. <yyyy-mm-dd HH:MM:SS>
ledger_range:    <start_line> .. <end_line>
sample:          attempts=<n> created=<n> refusal=<n> hold=<n> skip=<n> other=<n>
rate_before:     <x.xx>%   (from the same ledger, today, before the patch)
rate_after:      <x.xx>%   (created / (created+refusal+hold) in the sample)
files_changed:   <name> <sha256_before> <sha256_after>   (one line each)
diff_summary:    <one line per file: what changed and why>
reverted:        <yes|no>  <reason if yes>
blockers:        <what you could not do, stated plainly>
--- END ---
```

`rate_before` is known: **0.24% today** (23 created / 9,401 attempts as of 08:51).
Anything you claim above that has to be reproduced by the operator.

## What counts as a win

- `rate_after >= 10%` on the 200-attempt slice, with the same 24-window fleet and
  the same pool → real fix, ship it.
- `rate_after` between 0.5% and 10% → improvement, needs a second sample before we
  call it.
- `rate_after <= 0.5%` → no move; keep the backup, do not auto-revert, and explain
  what the sample ruled out.

## The specific defect to fix first

`stealth_driver.py:994-996` — the username pre-check builds a **new**
`requests.Session()` with `trust_env = False` and **no** `proxies`, so every
validation request leaves from the host IP (`116.107.170.27`, VN) while the signup
POST leaves from the pool exit (US). Same username, two different origin IPs.

Confirmed by reading the code. Whether it contributes to the 12-09 cliff is
**unproven** — treat it as a defect to fix and a hypothesis to measure, not as the
root cause. The fix is to run that request through the same pinned line the
attempt uses (and keep `trust_env = False`).
