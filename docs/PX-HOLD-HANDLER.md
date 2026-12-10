# Captcha V2 on join — PerimeterX press-and-hold handler

Investigation notes, results and the scripts that implement the handler.

Scope: the challenge Roblox serves when a **local game client** joins a place
(`gamejoin.roblox.com/v1/join-game`). This is **not** the signup Arkose challenge,
and it is not the account-creation PX challenge either. The signup challenge stays
detect-only; nothing in this branch clicks through it.

---

## 1. What the challenge actually is

A join attempt with a valid cookie returns:

```
POST https://gamejoin.roblox.com/v1/join-game
403 {"errors":[{"code":0,"message":"Challenge is required to authorize the request"}]}
rblx-challenge-id:   us-central-<uuid>
rblx-challenge-type: captchav2
rblx-challenge-metadata: <base64>
```

Decoding the metadata gives `{"challengeId": "...", "captchaType": "captchav2",
"siteKey": "A2A253FF-1976-11B1-856D-705A0E6D9F2E"}`.

The client renders that challenge in an embedded WebView2 page. When it is a
solvable widget the page contains the text **"Hold the button to confirm you're
human."**, a progress ring and a `Press and hold` button. When Roblox decides the
session is not eligible, the same endpoint returns a challenge that decodes to
`mode: CAPTCHA_MODE_INVALID`, `eligibleMethods: []`, no siteKey — a block, not a
puzzle. A block cannot be solved; the only remedy is a different session/account.

Distinguishing the two matters: solver APIs fail on the block case with
`unsupported service`, `ERROR_CHALLENGE_REJECTED` or `ERROR_CAPTCHA_UNSOLVABLE`,
which looks like a solver bug but is really the server saying "no puzzle here".

---

## 2. Reading the challenge from the client

The client logs every WebView2 navigation event, which is how we know what the
page is doing without screen-scraping:

```
[FLog::NewWebView2Browser] Webview handles hybrid javascript event
  {"feature":"challengeDisplayed","data":{"displayed":true}}
  {"feature":"challengeInitialized", ...}
  {"feature":"challengePageLoaded", ...}
  {"feature":"challengeParsed", ...}
  {"feature":"challengeInvalidated",
   "data":{"challengeType":"captchav2","errorCode":1,
           "errorMessage":"CaptchaV2 verification failed"}}
```

Log selection matters:

* Player logs are `*_Player_*.log`; the crash handler writes `*_CrashHandler_*.log`
  and the updater writes `RobloxPlayerInstaller_*.log`.
* A naive `*Player*.log` glob matches the **installer** log, which sorts newest
  whenever an update lands. That produced a whole batch of false "exhausted"
  verdicts until the glob was narrowed to `*_Player_*.log` with `Installer`
  excluded.
* Success is `game_join_loadtime` appearing in the log. Rejection is
  `challengeInvalidated`.

---

## 3. Driving the hold with UI Automation

The challenge lives inside the client's WebView2. The button is exposed to UI
Automation, so no image recognition is needed:

```
[17] ProgressBar 'Press and hold'   rect=977,381,16x16
[21] Button      'Press and hold'   rect=977,397,784x42   <- the target
[24] Text        'Reference ID <uuid>'
```

`uia_probe.ps1` dumps the tree, `uia_hold_gone.ps1` presses the button and waits
for it to disappear, `uia_hold_human.ps1` does the same with a humanised gesture.

Mechanics that matter:

* Press near the centre of the button, not the exact centre (`±20 px` x, `±8 px` y).
* The hold ends when the button disappears (~8 s), not after a fixed duration.
  Releasing early cancels; releasing late is fine.
* The verdict arrives asynchronously, up to ~25 s later, so the runner must wait
  for the log line rather than assume success from "button disappeared".

### Humanisation (uia_hold_human.ps1)

The first attempts were synthetic: teleport the cursor to the button, hold for a
constant time. Roblox rejected them (`errorCode: 1`). The current script:

* moves along a smoothstep-eased path in 18–30 steps, 12–34 ms apart,
* adds ±2 px jitter to every intermediate point,
* pauses 180–420 ms before pressing,
* while held, applies ±1 px tremor every 220–480 ms,
* releases after the button disappears or after a 14 s deadline.

---

## 4. The challenge only re-arms on relaunch

Repeated holds inside one client session do not produce a fresh challenge — the
page stays invalidated. Killing the client and launching again re-arms it. That
is what `try_rejoin_uia.py` does: for each account, up to `MAX_REJOINS = 5`
launch → hold → wait for verdict → kill → relaunch.

Measured outcomes on 20 supplier accounts:

| batch | joined | exhausted | dead accounts |
|---|---|---|---|
| first 5 | 5/5 | 0 | 0 |
| next 15 | 9/15 | 4 | 2 (`401`, `403 moderated`) |

Of the 14 that joined, 12 joined on their **first** launch; only 2 needed a
rejoin (one needed four).

---

## 5. The constraint that changes the strategy: launching rotates the cookie

Launching the client redeems an authentication ticket, and the redeem **rotates
`.ROBLOSECURITY`**. The copy held in `accounts.txt` becomes stale. This is why:

* accounts that failed a few times started returning `ticket_401` / `ticket_403`
  on later attempts even though the account itself was fine,
* retrying a failed join with the same stored cookie is self-defeating.

Operating rule adopted: **one launch per account.** If it does not join, do not
relaunch with the stored cookie — re-mint the cookie first or drop the account.

---

## 6. Other failure classes seen while testing

| signal | meaning | handling |
|---|---|---|
| `cookie_401` / `ticket_401` | cookie expired or already rotated | reject; never import |
| `ticket_403` + `User is moderated` | account banned (mass ban waves observed) | reject; never import |
| `no_verdict` | client exited/crashed before join | retry eligible only with a fresh cookie |
| `challengeInvalidated` | hold scored as non-human | rejoin (new challenge) or humanise further |
| `status 12 "Unable to join Game 211"` | account-level join refusal, no captcha | not fixable client-side |
| client dies ~26 s after launch | crash under a proxy tunnel (Crashpad, no join log) | see §7 |

Also: Roblox's auto-updater intercepts launches while it installs a new build
(`RobloxPlayerInstaller.exe -relaunch roblox-player:...`). Attempts during that
window never reach a challenge and look like failures. Always check that no
`RobloxPlayerInstaller` is running and that `Versions/` has stopped changing.

---

## 7. Region: creation region vs join region

Accounts created through a BR exit do not reliably join from a non-BR address.
Two approaches were tested:

* **Scoped tunnel** — `tun2socks` + WinTun, route only `128.116.0.0/16` through a
  BR residential proxy. The Roblox APIs become reachable from BR (`auth.roblox.com`
  answers in ~3.7 s), but the **game client crashes ~26 s after launch** with no
  join log: partial routing leaves the client with mixed-region traffic and its
  anti-cheat kills it. MTU must also be lowered (65535 → 1400), otherwise large
  packets stall.
* **Proxy sessions expire.** Nettify session strings carry `-time-240`; after
  240 minutes the same credentials stop working and every call fails with SSL EOF
  or connect errors. Always re-mint from the keeper pool before a run.

Conclusion: an SOCKS/HTTP proxy plus tun2socks is not sufficient for the game
client. A single-egress BR VPN (WireGuard/OpenVPN, UDP included) or verifying on
a machine that is natively in the region is required for region-matched joins.
Enabling 3D in the clone VMs to run the client there is **not** an option on this
host: `mks.enable3d = "TRUE"` took the whole machine down (Kernel-Power 41, no
bugcheck) minutes after the VM booted.

---

## 8. The join gate (production use)

The handler is used as a **gate**, not as a retry loop: an account may only enter
ZeroFarm after it has actually joined.

```
join_verify.py      one launch per account -> PASS only on game_join_loadtime
                    writes join_pass.txt / join_fail.txt
join_gate_sync.py   pulls unverified accounts from the signup hosts over SSH,
                    verifies locally, pushes join_pass.txt back to every host
zerofarm_bridge.py  read_created() drops anything not in join_pass.txt when
                    ZEROFARM_REQUIRE_JOIN=1  (fail-closed: no list => import nothing)
zerofarm-join-gate  cron job, script-only (no LLM), every 30 min
```

Fleet state at the time of writing: `ZEROFARM_REQUIRE_JOIN=1` in `.env` and in
`run_cycle.bat` / `imp.bat` on every host (the `.env` file is not auto-loaded by
the launchers, so the flag must be exported there too), `join_pass.txt` seeded
with the 14 accounts that joined, and the bridge verified to filter
(`join gate: N account(s) waiting for a join pass`).

---

## 9. Files

| file | purpose |
|---|---|
| `uia_probe.ps1` | dump the client's UI Automation tree (button rect, reference id) |
| `uia_hold_gone.ps1` | press the button, hold until it disappears |
| `uia_hold_human.ps1` | humanised hold: eased path, jitter, tremor, random timing |
| `try_rejoin_uia.py` | per-account launch → hold → verdict → kill/relaunch (max 5) |
| `try_rejoin_uia2.py` | same, plus stale-PX cleanup, humanised hold, verdict wait |
| `join_verify.py` | one-shot verifier used by the gate |
| `join_gate_sync.py` | fleet cycle: pull → verify → push `join_pass.txt` |
| `launch_local.py` | ticket → `roblox-player:` URL → newest installed client |
| `diag_account.py` | authenticated / ticket / redeem / join-game diagnostics |

## 10. Do not commit

`accounts*.txt`, `acct*.txt`, `pending.txt`, `join_pass.txt`, `join_fail.txt`,
anything containing `_|WARNING:` cookies, `.env`, proxy credentials or solver
keys. The scripts in this branch read those at runtime and never embed them.

## Measured: the signup block is not a solver problem

2026-12-10, two arms through the session-pinned pool (each line carries
`-sess-<id>-life-600`, so mint and submit leave from the same exit):

| arm | exit | what happened | verdict |
|---|---|---|---|
| A | 188.221.249.182 | solvehub mint OK in 15.5s (`_px3`, `_pxvid`, `pxcts`), planted, submit | 403, `CAPTCHA_MODE_INVALID`, `eligibleMethods=[]` |
| B | 178.93.20.248 | no mint, submit | 403, `CAPTCHA_MODE_INVALID`, `eligibleMethods=[]` |

A paid solve returns a cookie, and the cookie is accepted — but the signup
refusal is decided per action, above the cookie, with `shouldAnalyze:false` and
an empty `redemptionToken`. There is no challenge to redeem, so the solve cannot
convert and cannot clear the in-page hold.

Rule: call a solver only when `eligibleMethods` is non-empty (a real challenge).
`px_classify.py` returns `spend_ok` for exactly that, and `PX_MINT_GATED=1`
stops `base_driver` minting while the recent decisions are blocks.

## The 403 is truthful (no hidden creation)

Three signup POSTs through the pool, all answered `403 captchav2`, and the exact
usernames were then checked against the public API at +2 s and +12 s:

- `users/v1/usernames/users` returned no `data` entry (no id) at either check
- `auth/v1/usernames/validate` still answered `code 0 "Username is valid"` (i.e. available)

So a captchav2 refusal does not conceal a created account. Verification must still
be by API rather than by status code, because the reverse case - a 200 whose write
is delayed - is the one worth catching.

## What the user actually sees (photographed, not inferred)

A real Chrome on the datacenter exit, driven over CDP, renders the classic form
and, on Sign Up, a PX modal:

- title "Verify you're human", body "Hold the button to confirm you're human."
- a blue **Press and hold** button and a reference id, no selectable DOM node
  (canvas-drawn: `innerText` contains the string, no element does)
- a 9 s trusted press (`Input.dispatchMouseEvent`, tremor every 0.4 s) fills the
  progress bar and then answers **"Please try again"**; the modal stays

Repeating it with freshly minted `_px3`/`_pxvid`/`pxcts` planted in the same
browser on the same exit brings the modal back with a **new reference id**.
So a solver credit does not remove the page-level hold: the browser is still
needed to face it, and the hold is what fails - not the cookie.

Screenshots: px_hold_widget.png, px_hold_try_again.png, px_hold_with_tiam_cookies.png

## The minted cookie does reach the signup request

Chain measured end to end with a real Chromium jar on the datacenter exit:

1. solver returns `_px3` (651 B), `_pxvid` (36 B), `pxcts` (237 B)
2. `Network.setCookie` -> success for all three; `Network.getCookies` for the form
   URL lists all three on `.roblox.com`
3. the POST the page issues carries a **1415-byte Cookie header containing all three**
   (read from `requestWillBeSentExtraInfo`; `requestWillBeSent` omits Cookie, which is
   why an earlier read looked like an empty header)
4. answer is still `403`, `rblx-challenge-type: captchav2`, `MODE_INVALID`,
   empty `redemptionToken`, zero `eligibleMethods`

So the injection is not the failure point: the token is on the wire and unused.
`base_driver`/`stealth_driver` now read the jar back and print `verified=N/M`
instead of assuming the plant worked.

## What the solver actually returns, and the full-replay arm

`GET /v1/tasks/{id}` -> `solution` contains: `cookies` (9 of them, including the
site's own session cookies `GuestData`, `RBXSource`, `RBXcb`, `rbx-ip2` and the
`RBXEventTrackerV2`), `ip`, `useragent`, and `value: ""`. There is **no header
token** - the cookie set is the whole artifact, so a "plant the cookies"
integration is not dropping a second token.

Two things we did not replay before, and one of them mattered:

| arm | replay | result |
|---|---|---|
| cookie-only | 3 anti-bot cookies planted, desktop Chrome | 403 `captchav2` |
| full replay | all 9 cookies + `Emulation.setUserAgentOverride` to the solver's own UA | 403 `captchav2`, same body |

The solver's `ip` did match our proxy egress (/16 of the bridge exit), so the
token was minted on our exit - IP binding is not the problem. Replaying the UA
changed nothing either. What remains is the metadata: `shouldAnalyze:false`,
`eligibleMethods:[]`, `redemptionToken:""` - a refusal with no redemption path.

Note for integration hygiene: the driver plants *every* cookie the solver
returns, including `GuestData`/`RBXSource`/`rbx-ip2` from a foreign browser
session, over a page that already has its own. Planting only the anti-bot three
is the cleaner default; not measured either way, because both arms refuse.

## Could another provider solve *our* endpoint? Surveyed live, not from their docs

| provider | PX task | result today |
|---|---|---|
| tiam/solvehub | `perimeterx` (generic cookies) | works, cookies land on the wire, refused anyway |
| halva | `PerimeterXProxyless` / **`PerimeterXHoldProxyless`** | key valid (balance $0.5465), hold call rejects a synthesised blockScript |
| capsolver | `AntiPerimeterXTask` | `ERROR_TYPE_NOT_SUPPORTED` |
| funsolver | `AntiPerimeterXTask` | `ERROR_UNKNOWN_TASK_TYPE` |

The hold type is the only one built for the widget we actually see, and it demands the
block page's *signed* `blockScript` URL - `captcha.px-cdn.net/<appId>/captcha.js?a=&u=
&v=&m=&b=&h=`. Progression measured: no query -> `INVALID_PARAMS`; `u`+`v` present ->
`blockScript b/h do not describe an https request`. `b`/`h` are served only **inside a
PX block page**, and our flow never receives one: the page raises a challenge widget and
the API returns JSON `MODE_INVALID`. So the hold solver cannot be aimed at our session -
there is no blockScript to hand it - and a trusted human-quality press already fails in
that widget. Nothing on the provider side is missing; the door has nothing to solve.
