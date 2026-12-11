# Architecture

## One attempt, end to end

```
run_cdp_live.py  (supervisor, one process per host)
  └─ for each of 24 windows (stagger 4 s, gated on CPU < 85%):
       webview2_host.py  (one WebView2 process group per window, own profile dir)
         ├─ reads C:\px-signup\proxy.txt -> one line pinned for this attempt
         ├─ launches msedgewebview2 with --proxy-server=host:port
         │    (the host answers the proxy's 407 from proxy_config.credentials())
         ├─ opens https://www.roblox.com/signup
         ├─ stealth_driver.py runs the signup state machine:
         │     fill username/password/birthday
         │     fetch the csrf token + PX cookies
         │     POST https://auth.roblox.com/v2/signup
         │     classify the response -> created | refusal | hold | skip
         └─ appends one JSON line to cdp_live.jsonl
```

A window is **one account attempt**, not one session. Profiles are wiped every
100 attempts (`PROFILE_WIPE_EVERY`), which also drops the WebView2 HTTP cache.

## Files

| file | role | notes for you |
|---|---|---|
| `run_cdp_live.py` | supervisor: window pool, CPU gate, boot deadline, ledger writer, stop-file | `--windows`, `--stagger`; env knobs below |
| `webview2_host.py` | owns one WebView2, injects the proxy, exposes CDP **only when no proxy is set** | proxy line + 407 handling live here |
| `stealth_driver.py` | the signup state machine and response classifier | **the file the bug is most likely in** |
| `base_driver.py` | DOM/JS helpers, human-ish input, waits | shared by stealth_driver |
| `w32cdp.py` | CDP over websocket, target discovery | |
| `proxy_config.py` | `parse / load_all / load / url / server / credentials`, sticky pinning | `sticky_line()` matches `-session-` only |
| `vp_refill.py` | pool health + top-up (`python vp_refill.py [target] [life]`) | uses a neutral geo check, not Roblox |
| `cdp_loop.bat` | sets env knobs then loops `run_cdp_live.py` forever | the service actually runs this |
| `restart_clean.ps1` | hard restart: ends task, kills python + msedgewebview2, restarts | |

`C:\px-signup\ui3.dll`, `wheel.dll`, `wctl.dll` and the `.exe` helpers belong to a
**different** (player-client) route that is out of scope. Ignore them.

## Env knobs (set in `cdp_loop.bat`)

| knob | current | meaning |
|---|---|---|
| `POOL_PROVIDER` | vaultproxies | pool filter; note the refill rewrites `proxy.txt` in place, so this is effectively a no-op |
| `RESIDENTIAL_ONLY` | 0 | 1 would drop datacenter lines |
| `PX_NO_MINT` | 1 | never spend solver credit — keep it |
| `FAITHFUL_INPUT` / `FAITHFUL_SELECTS` | 0 | human-like typing/selection; measured NOT to change the rate |
| `PROFILE_WIPE_EVERY` | 100 | attempts before a profile dir is discarded |
| `ATTEMPT_DEADLINE` | 130 | seconds per attempt hard stop |
| `COOKIE_WAIT` | 30 | seconds to wait for PX cookies before submitting |
| `CDP_BOOT_DEADLINE` | 75 | seconds for WebView2 to expose CDP |
| `CPU_LAUNCH_LIMIT` | 85 (code) | don't start a window above this CPU %; ~1 attempt/min/window |
| `DIRECT=1` | unset | bypass the proxy entirely (diagnostics only) |

Throughput reference: 24 windows ≈ 23–24 attempts/min/host at CPU 55–70%. Going to
36 windows **reduces** it (CPU gate starves launches) — scale by adding hosts, not
windows.

## Ledger schema (`cdp_live.jsonl`, one JSON object per line)

| field | meaning |
|---|---|
| `kind` | `attempt` / `created` / `refusal` / `hold` / `skip` / `other` |
| `ts` | epoch seconds (float) |
| `ip` | the exit IP observed inside the page (not the country) |
| `w` / window | window index |
| `dur` | seconds the attempt took |

Never filter on `exit` — that field is a **country code**. Use `ip`.

## Where the fleet is controlled

- Scheduled task **`WinCacheSvc`** runs `cdp_loop.bat` in the console session
  (a service/SSH session cannot host WebView2).
- Stop: `schtasks /end /tn WinCacheSvc` then `restart_clean.ps1` to clear leftovers.
- A stale `RobloxPlayerBeta`-style dead process with `hwnd=0` is a known failure
  mode — the window must have a real handle before the driver will attach.
