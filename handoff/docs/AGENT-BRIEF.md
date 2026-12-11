# Agent brief

## Mission

The fleet drives Roblox's web signup (`https://www.roblox.com/signup`) inside
WebView2 windows, one account per window, through a datacenter proxy pool.
Until 2026-12-08 it created accounts on 12–30% of attempts. Since 2026-12-09 it
creates on ~0.2%. Restore the creation rate.

Your deliverable is **a measured fix**, not a theory. Two things must both be true
when you hand back:

1. `python C:\agent-work\tools\verify_env.py` passes with the fleet running.
2. A 200-attempt sample on the live ledger beats 10% creation.

## Vocabulary (these are ledger `kind` values)

| term | meaning |
|------|---------|
| **attempt** | one full signup try: page load → token → POST → classified result |
| **created** | account actually registered (a session cookie came back) |
| **refusal** | the signup POST returned `403` — the current wall |
| **hold** | PX showed a captcha/block surface instead of the form |
| **skip** | the window was abandoned before submitting (not a failure by itself) |

## Measured history (full ledger, per day)

| day | attempts | created | rate | refusals | holds |
|---|---|---|---|---|---|
| 11-30 | 18,760 | 5,704 | **30.4%** | 11 | 4,917 |
| 12-01 | 34,634 | 8,142 | **23.5%** | 82 | 11,588 |
| 12-05 | 33,767 | 4,070 | **12.1%** | 59 | 10,552 |
| 12-07 | 29,394 | 7,216 | **24.6%** | 33 | 8,709 |
| 12-08 | 28,342 | 5,163 | **18.2%** | 120 | 6,207 |
| 12-09 | 18,080 | 19 | 0.11% | **10,056** | 4,324 |
| 12-10 | 41,636 | 144 | 0.35% | **27,604** | 283 |
| 12-11 | 13,119 | 21 | 0.16% | 12,472 | 57 |

Two facts that constrain the search space:

- Holds ran 4,000–13,000/day even during the 30% days. **Holds were never the blocker.**
- The only thing that changed on 12-09 is the **403 refusal volume** (11 → 10,056/day).
  Whatever broke, broke on the submit path, not the page-load path.

## What the refusal looks like

```
POST https://auth.roblox.com/v2/signup  -> 403
headers:  rblx-challenge-type: captchav2
          rblx-challenge-id: <uuid>
body:     {"errors":[{"code":0,"message":"Challenge is required to authorize the request"}]}
          or a PerimeterX block config (appId + jsClientSrc) / "Challenge is required"
solver:   mode: CAPTCHA_MODE_INVALID , eligibleMethods: [] , actionType: ACTION_TYPE_WEB_SIGNUP
```

`CAPTCHA_MODE_INVALID` with an empty `eligibleMethods` means PX does not intend to
give this client a solvable challenge. A solver cannot fix that — see
`KNOWN-ISSUES.md` for the six providers already tested.

## Where to look first

1. **Diff the request we send today against one from a good day.** The ledger keeps
   every attempt; the wire shape lives in `stealth_driver.py` (`_signup_post`, token
   fetch, header assembly). A header that stopped being sent on 12-09 is the most
   likely single cause.
2. **Check what the page hands us before submit.** The `_px3` / `_pxvid` / `pxcts`
   cookies and the `rblx-challenge-id` in the page must match what the POST carries.
   A stale or missing cookie yields exactly this 403.
3. **Check client signals PX reads at boot** (WebView2 UA, `navigator.webdriver`,
   timezone/language, canvas/webgl). The block script is loaded from
   `captcha.px-cdn.net`; if it decides we are not a browser, it issues no challenge.

## Definition of done

- [ ] root cause written up with the evidence that proves it (log line, body, diff)
- [ ] fix implemented in `C:\px-signup`, baseline diff included in `CHANGES.md`
- [ ] `verify_env.py` green, fleet restarted cleanly by `restart_clean.ps1`
- [ ] 200-attempt sample ≥ 10% created, ledger line range quoted
- [ ] no rule in `RULES.md` broken; no credential printed or copied off-host

## If you get stuck

Write the question, what you tried, and the exact command output into
`C:\agent-work\QUESTIONS.md`. Do not guess at credentials, do not widen scope to
other hosts, and do not "test" by buying solver credit.
