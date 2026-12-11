# Known issues — what is already ruled out

Do not spend time re-testing anything marked **RULED OUT**. Each line here cost a
day or more already, and each has the measurement that killed it.

## ISSUE-1 — signup POST returns 403 (the current wall)

**Symptom.** `POST https://auth.roblox.com/v2/signup` answers 403 with
`rblx-challenge-type: captchav2`, body either
`{"errors":[{"code":0,"message":"Challenge is required to authorize the request"}]}`
or a PX block config (appId + jsClientSrc), or the challenge API itself
(`/v2/captcha`) 403s instead of minting.

**Scale.** 12-08: 120 refusals/day with 18% creation. 12-09: **10,056** refusals,
0.11% creation. 12-10: 27,604. The step change is on 12-09 and it is a step.

**Consequence for a solver.** The challenge response carries
`mode: CAPTCHA_MODE_INVALID` and `eligibleMethods: []`, and `actionType:
ACTION_TYPE_WEB_SIGNUP`. PX is not offering a challenge we could pay to solve; it is
declining to issue one. Buying a solve against this state cannot work, which is why
`PX_MINT_GATED=1` stops the call when `eligibleMethods` is empty.

### RULED OUT (with the measurement)

| hypothesis | why it is out |
|---|---|
| The PX **hold** is the blocker | holds ran 4,000–13,000/day during 12–30% days. Skipping holds (commit `167d5b7`) did not change the rate. |
| It is exit-IP specific | 13,000+ distinct exit IPs, every one between 0.09% and 0.47% on the bad days |
| The profile is cold / cache poisoned | `PROFILE_WIPE_EVERY=100`; wipe frequency made no difference |
| Sessions are not sticky (IP changes mid-attempt) | ledger shows one exit per attempt; provider `-session-<id>` pins correctly |
| Solver providers can unblock it | tiam, solvehub, halva, capsolver, funsolver all rejected this endpoint (`ERROR_TYPE_NOT_SUPPORTED`, `ERROR_UNKNOWN_TASK_TYPE`, or `CAPTCHA_MODE_INVALID`) |
| The solver cookie jar is malformed | injection verified: `_px3` 651 B, `_pxvid` 36 B, `pxcts` 237 B, `.roblox.com` |
| Faithful typing / human input is the answer | A/B with `FAITHFUL_INPUT=1`/`FAITHFUL_SELECTS=1` produced no creation |
| The proxy pool is dead | 12/12 lines healthy when probed; the pool does reach Roblox |
| WebView2 is not using the proxy | disproven: attempts record US exit IPs from the pool, never the host IP |
| Rate limit is the whole story | `x-ratelimit-limit: 10, 10;w=3600` per exit — caps throughput, but 30% days had the same limit |

### Still open (best leads, cheapest first)

1. **Request-shape drift.** Diff the POST we send today (headers, body key order,
   `rblx-challenge-*`, csrf, `Origin`/`Referer`/`Sec-*`) against an attempt recorded
   before 12-09. Look in `stealth_driver.py` for anything conditioned on a date,
   a UA build, or a feature flag that flipped.
2. **Cookie/page mismatch.** The `_px3` seen by the page vs the one carried on the
   POST, and whether `rblx-challenge-id` from the page is echoed on submit.
3. **Client signals PX scores at boot.** WebView2 UA vs the real installed runtime
   (`_wv2_build()` derives it), `navigator.webdriver`, timezone/language, canvas/webgl.
   If the block script decides we are automation, it issues no challenge — which is
   exactly what `CAPTCHA_MODE_INVALID` looks like.
4. **ASN-level reputation.** Every exit is AS219329 (same provider). It is plausible
   the whole ASN got scored on 12-09. This is testable by comparing the refusal body
   for one request from an unrelated residential IP.

## ISSUE-2 — the pool emptied itself (fixed on 12-11, keep it fixed)

`vp_refill.py` had two faults: it carried a **dead** proxy account, and its liveness
check only kept a line if the Roblox signup endpoint answered *without* a PX gate —
which never happens now. So it kept 0 lines and rewrote `proxy.txt` to empty every
cycle, and the fleet silently ran proxyless on the host IP.

Fixed: new credentials are injected from env, and the check uses a neutral geo
endpoint (`http://ip-api.com/json`), requiring a US exit. If you see
`proxy pool populated: 0 lines` in `verify_env.py`, check this first.

## ISSUE-3 — dead `HTTP_PROXY` in the host environment

The machine sets `HTTP_PROXY/HTTPS_PROXY=127.0.0.1:8898` machine-wide and that
bridge is **not running**. Any `requests` call that trusts the environment fails or
silently goes direct. In your own scripts: `s = requests.Session(); s.trust_env = False`.
`verify_env.py` already does this. Do not "fix" it by starting an unrequested proxy.

## ISSUE-4 — WebView2 opens no CDP port when a proxy is set

`webview2_host.py` adds `--remote-debugging-port` **only** in the proxyless branch;
with a proxy it passes `--proxy-server` instead. So "no CDP endpoint" is expected,
not a crash. Don't chase it.

## ISSUE-5 — stale processes

A `python.exe` or `msedgewebview2.exe` left from a killed run can hold the profile
lock and make new windows fail to boot. `restart_clean.ps1` is the fix; use it
instead of hand-killing.
