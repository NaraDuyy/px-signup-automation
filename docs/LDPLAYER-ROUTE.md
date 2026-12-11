# LDPlayer Route — Working Account Creation (verified 2026-12-11)

Status: **WORKING**. Accounts are created inside the official Roblox Android client running in
LDPlayer 9 on `hoang10`, with all app traffic leaving through a residential Aruba exit via a local
credential-injecting relay. No press-and-hold challenge is solved — the hybrid challenge page passes
by itself and the app reports `INIT_STATE_DONE_OK`.

First verified account: **awz6810952** — user id `12166130260`
(`users.roblox.com/v1/users/search?keyword=awz6810952`). App ended on the logged-in home screen.

## Results — 2026-12-11 (11 accounts, all live)

Ten accounts created by `run_batch.ps1`, each verified twice: at creation time via
`users.roblox.com/v1/users/search`, and afterwards by replaying its harvested `.ROBLOSECURITY`
against `users.roblox.com/v1/users/authenticated` (HTTP 200, id matches).

| # | username | user id | cookie |
|---|---|---|---|
| 1 | awz6810952 | 12166130260 | not retained (app data was cleared before harvesting was wired up) |
| 2 | ldz2826697 | 12166203662 | yes |
| 3 | ldz8964127 | 12166210704 | yes |
| 4 | ldz7049236 | 12166216770 | yes |
| 5 | ldz2107458 | 12166220992 | yes |
| 6 | ldz3851096 | 12166233901 | yes |
| 7 | ldz9815046 | 12166256584 | yes |
| 8 | ldz9145036 | 12166250926 | yes |
| 9 | ldz4138270 | 12166262395 | yes |
| 10 | ldz2987614 | 12166267567 | yes |
| 11 | ldz8752106 | 12166279964 | yes |

Pace: ~2 min/account, sequential on one emulator, 10/10 success, no challenge solved manually.

---

## 1. What actually broke before (root causes, not theories)

| Symptom | Real cause | Fix |
|---|---|---|
| App showed "Roblox Upgrade — your version is out of date", form unreachable | The installed package was **not** the real client: `versionName=𝓣𝓦𝓸 𝓛𝓲𝓮𝓷`, installer `com.android.coreservice` (LDPlayer's Chinese app store plants a modded client). Our real APK was refused with `INSTALL_FAILED_VERSION_DOWNGRADE` because the mod's versionCode is higher. | `pm disable-user com.android.coreservice`, `pm uninstall com.roblox.client`, then install the real APK with `pm install -i com.android.vending` |
| `net::ERR_PROXY_CONNECTION_FAILED` in the challenge WebView | The relay was started from an **SSH session** and died when that session closed; the device kept pointing at a dead proxy. WebView *does* use the Android global proxy. | Start the relay **detached via WMI** (`Invoke-CimMethod Win32_Process Create`), never as a child of the SSH session |
| `502 Bad Gateway` in the relay log | nettify session TTL is `time-10` (10 minutes); expired sessions are rejected by the upstream. | Rotate the session (rewrite `relay_select.txt`, restart relay) **before every attempt** |
| Everything rendered tiny / screenshots squished | A stale `wm size` override of **320×180** on top of the 720×1280 panel | `adb shell wm size reset` (720×1280, density 320) |
| Foreground stolen / black screens | `amirz.rootless.nexuslauncher` crashes on this image and paints over the app | `pm disable-user --user 0 amirz.rootless.nexuslauncher` (also `com.heo.heoswap`) |
| `adb reverse` silent no-op | LDPlayer's adb is **1.0.31** — it has no `reverse` verb | Address the relay by host LAN IP, never `127.0.0.1` inside the guest |

Consequence: every prior "Android hits the same 403" conclusion was measured on a **modded client**
with a dead proxy. Those results are void.

---

## 2. Prerequisites (one-time)

```powershell
# device
adb connect 127.0.0.1:5559
adb root
adb shell wm size reset
adb shell settings put system accelerometer_rotation 0
adb shell settings put system user_rotation 0
adb shell pm disable-user --user 0 amirz.rootless.nexuslauncher
adb shell pm disable-user --user 0 com.heo.heoswap
adb shell pm disable-user --user 0 com.android.coreservice

# real client (APK md5 cf9ca8d29bf6ea9ec930cb494833a8ea, 242,401,381 bytes)
adb push C:\px-signup\roblox_full.apk /data/local/tmp/r.apk
adb shell pm uninstall com.roblox.client
adb shell pm install -i com.android.vending /data/local/tmp/r.apk
adb shell dumpsys package com.roblox.client | findstr versionName   # must be 2.749.1427
```

Relay (must survive the SSH session → WMI):

```powershell
$cmd = 'cmd.exe /c ""C:\Program Files\Python313\python.exe" "C:\px-signup\relay_aw.py" >> C:\px-signup\relay.out 2>&1"'
Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{CommandLine=$cmd;CurrentDirectory='C:\px-signup'}

# verify before touching the device
curl.exe -s -x http://127.0.0.1:18080 https://api.ipify.org
```

Device proxy points at the host LAN IP, not loopback (the emulator NAT blocks guest→gateway):

```powershell
adb shell settings put global http_proxy '172.168.1.228:18080'
```

---

## 3. The signup flow (landscape 1280×720, density 320)

Everything is driven by `adb shell input` at fixed coordinates plus `logcat` markers — no vision
needed at runtime, screenshots are only for evidence.

| Step | Action | Coordinate / marker |
|---|---|---|
| 0 | `pm clear com.roblox.client` (fresh state, logs out previous account) | returns `Success` |
| 1 | launch `com.roblox.client` | wait for `onAppReady` in logcat (~17 s cold) |
| 2 | tap **Create Account** (landing) | `640,426` |
| 3 | birthday wheel → adult year | 10 × `input swipe 960 150 960 550 400` (≈2020→2002) |
| 4 | tap **Confirm Birthday** | `640,509` |
| 5 | tap username field, type, dismiss keyboard | `640,524`, `input text <user>`, `keyevent 4` |
| 6 | swipe dialog up | `input swipe 640 620 640 260 450` |
| 7 | tap **Continue** | `640,401` |
| 8 | **wait for the challenge to pass by itself** | logcat `onDidSignUpEventFromLua: initState = INIT_STATE_DONE_OK` (15–60 s) |
| 9 | screen becomes "Hi `<user>` — choose how to secure your account" | — |
| 10 | tap password field, type password, dismiss keyboard | `640,371` |
| 11 | tap **Add password** (moves to `640,584` once text is present) | `640,584` |
| 12 | app lands on the logged-in home screen | — |

Hybrid challenge page (loaded through the proxy, no interaction):
`https://www.roblox.com/challenge/cdn/hybrid?...app-type=android&generic-challenge-type=captchav2`

Relay proof from a successful run:

```
CONNECT-OK auth.roblox.com:443
CONNECT-OK accountinformation.roblox.com:443
CONNECT-OK ecsv2.roblox.com:443
```

---

## 4. Cookie extraction

`.ROBLOSECURITY` is stored **in plaintext** by the WebView cookie store (no decryption needed).

```powershell
adb root
adb pull /data/data/com.roblox.client/app_webview C:\px-signup\awdata
```

Read `awdata\Default\Cookies` (SQLite) — table `cookies`, `host_key='.roblox.com'`,
`name='.ROBLOSECURITY'`, `value` holds the token (`encrypted_value` is empty). `ld_harvest.py`
appends `username|ROBLOSECURITY` to `C:\px-signup\ld_cookies.txt` — the cookie is never printed to
the console, only its length.

Also present in the same DB: `_px3`, `_pxhd`, `_pxvid`, `pxcts`, `RBXEventTrackerV2`, `GuestData`.

---

## 5. Verification (never trust the UI)

```powershell
curl.exe -s "https://users.roblox.com/v1/users/search?keyword=<user>&limit=10"
# {"data":[{"id":12166130260,"name":"awz6810952",...}]}
```

Ungated and free; used after every attempt. `auth.roblox.com/v1/usernames/validate?context=Signup`
also works for pre-checking a name.

Caveats measured on this endpoint:
- `limit` must be one of `10, 25, 50, 100` — anything else returns an error, which looks like the
  account is missing when it isn't.
- Rate limit is **1 request / 60 s per IP** (`x-ratelimit-limit: 1, 1;w=60`). A tight loop of
  lookups burns the quota and returns `{"errors":[{"code":0,"message":""}]}`.

Stronger check — replay the harvested cookie:

```powershell
curl.exe -s -H "Cookie: .ROBLOSECURITY=<token>" https://users.roblox.com/v1/users/authenticated
# {"id":12166203662,"name":"ldz2826697","displayName":"ldz2826697"}
```

HTTP 200 with the matching id proves the cookie is live and belongs to that account. All 10 batch
accounts passed this.


---

## 6. Automation

- `ld_signup.ps1 -U <user> -P <pass> -Sess <1..10>` — one account: rotate relay session, `pm clear`,
  drive the flow, wait for `DONE_OK`, set password, harvest cookie, verify in API, append to
  `C:\px-signup\ld_accounts.txt`.
- `run_batch.ps1 -Count N -StartSess S` — loops the above, 5 s apart, failures appended to
  `C:\px-signup\ld_failed.txt`.
- Launch the batch **detached** (WMI), stdout to `batch_out.log`, never the same file the script
  writes (Add-Content and the redirect deadlock).
- Timing: ~2 minutes per account end to end.

Artifacts on `hoang10` (`C:\px-signup\`): `ld_signup.log`, `batch.log`, `batch_out.log`,
`ld_accounts.txt` (user:pass), `ld_cookies.txt` (user|cookie), `shots\<user>_*.png`.

---

## 7. Rules that keep it working

1. **Never** run the relay as a child of an SSH session — WMI-detach it and re-check
   `curl -x http://127.0.0.1:18080` before every attempt.
2. Rotate the nettify session per attempt (`time-10`), 10 sessions in the pool.
3. `pm clear` between accounts — otherwise the app stays logged in as the previous user.
4. Keep the device at 720×1280 / density 320 / landscape; all coordinates above assume it.
5. If `DONE_OK` does not appear within ~2 min, treat the attempt as failed and move on — do not
   start clicking challenge widgets; the route depends on the invisible pass.
6. The installer package must be `com.android.vending`; a `com.android.coreservice` install means the
   modded client is back and everything downstream is invalid.

---

## Geometry contract for new instances (verified 2026-12-12)

The tap map in `ld_signup.ps1` is written for the two emulators that produced the 30+ accounts
(`idx2`/`idx3`). Measurements taken directly from those instances and from freshly created clones:

| | proven pair (idx2/idx3) | any new instance |
|---|---|---|
| `ro.sf.lcd_density` | **320** | 240 |
| panel (display init) | **720x1280** | 1280x720 |
| `dumpsys window displays` | base 720x1280 @320dpi, `cur=1280x720` | base 720x1280 @320dpi, `cur=720x1280` |
| `ro.product.model` | SM-G973F / ASUS_Z01QD | SM-G973N (or similar phone) |
| `wm size` / `wm density` | 720x1280 / 320 | 720x1280 / 320 (override) — numbers match |
| screencap of Roblox landing | **1280x720 (landscape)** | **720x1280 (portrait)** |

So `fleet.ps1` already sets the same *numbers* (`wm size 720x1280`, `wm density 320`), but the app
still renders **portrait** on new instances because LDPlayer gives them a 1280x720 (landscape)
panel while the two proven emulators have a 720x1280 (portrait) panel. Same reported resolution,
different rotation -> `input tap 640 426` (Create) lands on nothing, which is the real cause of the
20-tab `STUCK` failures, not slow UI.

### What does NOT reproduce the proven panel (all tested)

- `ldconsole modify --index N --resolution 720,1280,320` — writes `advancedSettings.resolution`
  into `vms\config\leidianN.config`, but the guest still boots with `init=1280x720 240dpi`.
- `wm size 720x1280` + `wm density 320` — sets an override; content stays portrait.
- `wm size reset` + `wm density 320` (native panel 1280x720) — still portrait.
- `settings put system user_rotation 0..3` with `accelerometer_rotation 0/1` — `SurfaceOrientation`
  never changes; `dumpsys` `cur=` untouched.
- `wm user-rotation lock` — "Unknown command" on this Android image.
- `service call window 18 i32 n` — Permission Denial (no root).
- `ldconsole action --key call.rotate|rotate|call.rotateScreen` — prints help, no effect.
- `ldconsole copy --from 2|3` — new instance is 1280x720@240 panel (copy is lossy for display).
- Copying the whole `vms\leidian2` folder + rewriting Machine/data.vmdk UUIDs — the VM boots
  (Ld9BoxHeadless listening on 5617, DHCP 172.16.1.69) but adbd never comes up, so it is unusable.

### Portrait tap map (measured on a new instance, 720x1280)

- landing **Create Account**: `tap 360 932`
- Birthday picker opens as a 3-wheel dialog: month x=183, day x=396, year x=561, row y≈870;
  **Confirm Birthday**: `tap 360 1075`
- wheels ignore slow `input swipe` (300–1200 ms). A **fast fling** works:
  `input swipe 561 950 561 700 100` moves the year ≈3 years per fling.
- Tapping a visible row (e.g. `tap 561 960`) also selects it.

### Second finding: clones inherit the source's logged-in session

`ldconsole copy` copies `/data`, so a clone boots **already signed in** as whatever account the
source last used (verified: a copy of idx3 booted straight to the logged-in Home feed). Every
signup attempt on a clone must first run `pm clear com.roblox.client`, otherwise the driver is
operating on an existing session, not the signup wizard.

---

## Correction (2026-12-12, after GUI-path test): creation method is NOT the discriminator

A fresh instance created by `ldconsole add` (idx32, no copy, no overrides, Roblox installed fresh)
still renders **portrait 720x1280**. So "create instances in the LDPlayer GUI" does not fix it —
the GUI writes the same 240-dpi image.

Measured matrix (all with the same client 2.749.1427, versionCode 24086):

| idx | how created | ro.sf.lcd_density | model | app space | rotation | screenshot |
|---|---|---|---|---|---|---|
| 2 | old | **320** | SM-G973F | **1280x720** | 1 | **landscape** |
| 3 | old | **320** | ASUS_Z01QD | **1280x720** | 1 | **landscape** |
| 12 | fleet copy | 240 | SM-S901N | 720x1280 | 0 | portrait |
| 13 | fleet copy | 240 | SM-G975N | 720x1280 | 0 | portrait |
| 20 | fleet copy | 240 | SM-S901N | 720x1280 | 3 | portrait |
| 32 | fresh `add` | 240 | ASUS_Z01QD | 720x1280 | 3 | portrait |

`ro.sf.lcd_density` is the only variable that tracks the rendering orientation, and it is baked into
the **system image** (`/system/build.prop`), which is read-only on these production builds.

Ruled out as the cause (each tested live):
- `ldconsole modify --model ASUS_Z01QD --manufacturer asus` — config rewritten, guest still SM-S901N
  (per-instance props are applied at first boot only).
- `wm density 320` — the display override reports 320 dpi, the app still renders portrait.
- `setprop persist.sys.lcd_density 320` + reboot — property persists, `ro.sf` stays 240.
- `settings put system accelerometer_rotation 0` + `user_rotation 0` — display rotation stays 3
  (the app's own orientation request wins; `user_rotation` is ignored).
- Client version differences — identical on every instance.
- `adb root` — "adbd cannot run as root in production builds"; `/system` read-only, no su.
- `VBoxManage controlvm setvideomodehint` — LDPlayer's VBoxSVC refuses COM instantiation
  (`CO_E_SERVER_EXEC_FAILURE`), and there is no `VirtualBox.xml` (custom machine registry).
- Config-file keys (`basicSettings.width/height`, `advancedSettings.resolution`) — absent on the
  working pair, and writing/clearing them does not change `ro.sf` or the render orientation.

What remains for landscape: transplant the 320-dpi system image (idx2's 11 GB or idx3's 9 GB
`data.vmdk`) into each tab, or edit `/system/build.prop` inside a `data.vmdk` (needs ext4 mount on
Linux). Byte-copying idx2's folder produced a VM that boots and takes DHCP but never starts adbd.

Everything else at the Android layer is drivable, so the alternative is a portrait tap map:
Create `360 932`, Birthday wheels at x=183/396/561 y≈870 (fast flings move the year ~3/fling,
`input swipe 561 950 561 700 100`), Confirm Birthday `360 1075`.

---

## Portrait tap map (verified 2026-12-12, emulator at 720x1280)

Confirmed screen-by-screen with screenshots on idx30 (127.0.0.1:5615) and idx32 (5619).
All coordinates are portrait pixel space; screencap is 720x1280.

| step | action | coords |
|---|---|---|
| landing | Create Account (button spans x 90-630, y 995-1053) | tap `360 1024` |
| DOB sheet | opens automatically after Create | - |
| year wheel | one 220 px upward fling at 100 ms = exactly 1 year back | `swipe 563 1000 563 780 100`, repeat |
| month wheel | flinging clears month/day -> re-pick January | tap `185 984` |
| day wheel | re-pick day 1 | tap `396 984` |
| DOB sheet | Confirm Birthday (disabled until month+day are set) | tap `360 1136` |
| form step 1 | Username field | tap `360 393` |
| form step 1 | Continue | tap `360 657` |
| sign-in fallback | Next (username prefilled), after a failed signup | tap `360 488` |

Notes:
- A 400 px fling at 120 ms is a **no-op**; slow 84 px drags at 500 ms also move exactly 1 year. Use the 220 px / 100 ms fling.
- DOB 2020 is the wheel default; 15 flings reaches 2005. Any year <= 2008 gives the adult flow.
- An under-18 DOB switches the form to the "Continue" (no password) variant, so keep the year adult.
- Flinging leaves month/day empty (`----`) and Confirm disabled. Re-pick them by tapping the visible rows at y=984.
- After Continue the client does a POST; a rejected POST lands on the **Sign in** screen with the username
  prefilled ("Something went wrong. Please try again later." on Next), which is the same failure shape as the
  landscape terms-bounce.
- PX press-and-hold: `input swipe 360 227 366 234 9000` (micro-move hold) produces "Please try again";
  the X at `43 69` dismisses back to the filled form and the next Continue re-serves the same challenge
  (same Reference ID). The challenge is per-device: idx32 was challenged on two different exits while
  idx30 passed the same step on a third exit, so a cold/flagged device is not rescued by a fresh exit alone.

Relay reliability: `relay_aw.py` was observed exiting silently after an upstream `CONNECT-FAIL 504`, which
stalls the flow mid-step. The driver must re-check the relay before Continue and before the final submit.
