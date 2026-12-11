# Rules — hard boundaries

These are not style preferences. Breaking one ends the engagement, and some of them
are why the sandbox exists at all.

## 1. Host boundary

- **You may work on `hoang9` only** (`100.78.45.10`, hostname `desktop-t8i27qk`).
- Never initiate a connection to `100.90.163.120` (the operator's machine) or
  `100.115.116.16` (`hoang10`, the second production host). Not ping, not SSH,
  not a port scan, not an HTTP request. The operator's ports are firewalled from
  this host; do not try to get around it.
- Do not join or reconfigure Tailscale, add routes, or install remote-access tools.
- No other machine exists for you. If a task seems to need one, write it in
  `QUESTIONS.md` instead.

## 2. Data boundary — never leaves this host

| thing | rule |
|---|---|
| `C:\px-signup\proxy.txt` | You may read it programmatically to run the fleet and to count lines. **Never print its lines, never copy it off-host, never paste it into a tool.** |
| `C:\px-signup\created.txt` | The credential vault. Never open it for reading in full, never print, never copy, never count lines into a report. |
| cookies / `ROBLOSECURITY` / `RobloxCookies.dat` | never read, print, or transmit |
| `C:\Users\ADMIN\.ssh`, browser profile DBs, DPAPI blobs | not yours; do not read |
| anything you write into a report | must contain zero credentials, zero full proxy URLs, zero cookies |

When you need to show a proxy result, show **exit IP + country** only, e.g.
`92.112.71.176 / United States`.

## 3. Network boundary

Allowed outbound destinations:

- `*.roblox.com`, `*.rbxcdn.com` (the product under test)
- the proxy gateway named in `proxy.txt` (that is how the fleet egresses)
- `http://ip-api.com` (pool health checks only)

Everything else is disallowed: pastebins, gists, cloud storage, LLM/HTTP APIs,
webhooks, DNS tunnels, other tailnet hosts. If you need a package, ask first —
do not `pip install` from arbitrary indexes.

## 4. Money boundary

- `PX_NO_MINT=1` stays. Do not buy a captcha solve, do not enable a solver provider,
  do not add credit to anything.
- Do not subscribe to, sign up for, or trial any new service.

## 5. Destructive-action boundary

- `cdp_live.jsonl` and `created.txt` are append-only. Never delete, truncate, rotate,
  or rewrite them. If you need a clean sample, record the line range instead.
- Do not hand-edit `proxy.txt`. It is owned by `vp_refill.py`; run that instead.
- Do not wipe profile directories outside the normal `PROFILE_WIPE_EVERY` rotation.
- Do not change `cdp_loop.bat` env knobs to experiment with spend or volume without
  recording it in `CHANGES.md` and reverting after the measurement.

## 6. Change control

- Work in `C:\px-signup`. `C:\agent-work\bundle` is a pristine baseline — diff
  against it, never copy it over the live tree to "reset" without saying so.
- One logical change at a time, dated entry in `C:\agent-work\CHANGES.md`:
  what, why, the command you ran, and the measured effect.
- If a change does not measurably help, revert it and record that it was reverted.

## 7. Honesty

- Every number in a report must come from a command you ran, with the log or ledger
  line range that produced it.
- If a test did not run, write "not run". If a fix is a guess, write "unproven".
- Do not report an account as created unless the ledger recorded `created`, and do
  not report a rate without stating the sample size and time window.
