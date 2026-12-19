# Face-lock unlock — Roblox "Account locked" · Persona liveness (branch `facelock-unlock`)

Accounts whose cookie answers `403 User is moderated` on `/v1/users/authenticated` are **face-locked**.
Roblox only offers a **native Persona liveness challenge** for them (`biometricType: personaliness`,
`renderNativeChallenge: true`, `eligibleMethods: []`) — there is no web camera URL, no KYC stage and
no API field to solve. The unlock flow is reached through the deep link
`roblox://navigation/account_unlock?user_id=<id>` and is rendered by the Roblox Android client itself.

This pipeline drives that flow inside LDPlayer on **hoang9** and feeds a virtual camera (WeCam) a
real-person clip chosen live to match whatever instruction Persona is showing. The only verdict
that counts is `probe <line>` → **`200`** — an in-app "Success" overlay is **not** an unlock.

State (2026-12-19): cookie login works again (see "UID drift"), the tracker loop runs the full
Persona sequence, but **no `200` has been observed yet** — see "Open".

---

## Pipeline

```
 export_facelocked_100.txt        line = user:password:ROBLOSECURITY   (never commit)
        │  facelock_pipeline.py probe <line>     → 403 moderated ?
        ▼
 facelock_pipeline.py prepare <line>
        │  build Cookies DB v21 from the device's live file, INSERT .ROBLOSECURITY row
        │  adb push → inj3.sh : cp → chown $UID → chmod 600 → rm Cookies-journal
        │  relaunch app → read back appStorage.json "Username"
        ▼
 Roblox app:  Account locked  →  Continue  →  native Persona liveness
        │
        │  autotrack.py (run as scheduled task h9trk on hoang9)
        │    prompt_reader.classify(screen)  → center | tilt_down | tilt_up | look_left | look_right
        │    toast template match            → "Move closer" / "Center yourself"
        │    → copy the matching clip over the WeCam playlist row and play it (hotkey)
        ▼
 facelock_pipeline.py probe <line>   → 200 = unlocked, 403 = still locked (one more attempt)
```

---

## Components

| File | Host | Role |
|---|---|---|
| `facelock/facelock_pipeline.py` | desktop → hoang9 | `probe <n>`, `prepare <n>`, `deeplink <uid>`, `vulkan`, `egress`; `read_triplet(i)` → `(user, pass, cookie)` |
| `facelock/autotrack.py` | hoang9 `C:\agent-work\fa\` (task `h9trk`) | live tracker: screen → instruction → clip switch; 18 s auto-zoom, 45 s auto-unzoom, Success latch clear, `--uid` |
| `facelock/prompt_reader.py` | same | `classify(im)` over the prompt text strip `(0,640)-(720,800)`; word crop `(348,705)-(455,751)` breaks tilt/look ties; gate-score helper |
| `facelock/pose_tracker.py` | same | screen capture (tunnel-first) + helpers used by autotrack |
| `facelock/turn_build.py` | desktop | builds the pose clips from Pointing'04 stills (wide framing, Haar centring, `vflip,hflip`, mirror-pad seam fix, `_z` zoom twins) |
| `facelock/identity_build.py` | desktop | builds an identity clip set from a Pointing'04 subject |
| `facelock/video_variants.py`, `facelock/handheld.py` | desktop | `_a`/`_b` variants + synthetic handheld shake |
| `faceid_guard.py` | hoang10 | (existing) unrelated guard |
| `h9srv.py`, `h9run.py`, `h9trk.ps1`, `inj3.sh`, `pxrelay.py` | hoang9 | HTTP helper (`/ps`, `/shot`, `/key`), runner, task wrapper, cookie-DB injector, egress relay |
| `docs/FACELOCK-UNLOCK.md` | — | this file (instructions + notes) |
| `facelock/INVESTIGATION.md` | — | full lab notebook (rounds 1–24: lock mechanics, egress, LDPlayer, WeCam, tap map) |

**Not in git (by policy):** `export_facelocked_100.txt`, cookie DBs (`*.db`, `fl_v21.db`), `appStorage.json`
copies, screenshots, built clip sets (`identities/`), the Pointing'04 corpus (`identities_src/p04`),
model weights, APKs, `prompt_templates/*.png` (they are PNG so `.gitignore` drops them — they live on
hoang9 at `C:\agent-work\fa\prompt_templates\`).

---

## Runbook (hoang9, LDPlayer `leidian2`, adb `127.0.0.1:5559`)

### 0. After a reboot (everything is volatile)

```powershell
Start-ScheduledTask launch2          # ldconsole launch from SSH is a no-op
# wait for sys.boot_completed=1, adb connect 127.0.0.1:5559
sh  C:\agent-work\vkdis.sh           # re-apply the Vulkan bind-mount mask (9.1.67 SIGSEGV fix)
Start-ScheduledTask h9srv            # 127.0.0.1:8765 (POST /ps /shot /key)
Start-ScheduledTask h9relay          # 127.0.0.1:18080 relay
Start-ScheduledTask h9wecam          # WeCam — playlist comes back EMPTY, re-add 6 rows
adb reverse tcp:18080 tcp:18080
adb shell settings put global http_proxy 127.0.0.1:18080
adb shell pm grant com.roblox.client android.permission.CAMERA
```

WeCam `.wcp` must hold **exactly 6 rows** (center, tilt_down, tilt_up, look_left, look_right, front);
`row 6 = clip_front.mp4` must be the same identity (p09) as the rest. Re-verify after every WeCam start.

### 1. Egress (the variable — a dead relay shows as timeouts, not 401)

`settings put global http_proxy 127.0.0.1:18080` → `adb reverse` → `h9relay` (`pxrelay.py` on
`127.0.0.1:18080`) → upstream from `proxies_https.txt` (keep only entries that curl 200 on
`https://www.roblox.com`; the relay pins one upstream and rotates on failure).
429 on `start-liveness-verification` is **per egress IP** — rotate upstream, don't retry same IP.

### 2. Pick a live line and probe

```bash
python facelock_pipeline.py probe 10        # 403 moderated = usable
```
The pool drifts: re-probe before injecting — a token can flip `403 → 401` between attempts
(launching the app with a moderated cookie often signs the account out: next probe is 401).

### 3. Login with only a cookie (never username/password)

```bash
python facelock_pipeline.py prepare 10
```
It reads the export line, rebuilds the v21 Cookies DB, installs it with `inj3.sh` and relaunches;
success = `appStorage.json` shows `Username: <name>`. Then the app opens on **"Account locked"**.

> **UID drift — the "still on the welcome page" bug (fixed 2026-12-19).** After a clean reinstall
> (`adb uninstall` + `install-multiple`) the app's Linux uid changed **10026 → 10066**. The old
> `inj3.sh` hard-coded `chown 10026:10026`, so the injected Cookies file (mode 600) was owned by a
> uid the app could not read → CookieManager returned nothing → app sent no `Cookie` header
> (`401 {"code":9002,"subcode":0,"message":"Authentication token is missing"}`, body 82) → welcome
> page, even though the row was physically in the DB. `inj3.sh` now derives the owner from the live
> file: `U=$(stat -c %u $D/Cookies)` (fallback `dumpsys package com.roblox.client | grep userId=`),
> then `chown $U:$U`. The captcha fleet never had this because it chowns its own install's uid
> (10028) — and its WebView is still 91.0.4472.114 (cookie schema **v14**), while hoang9's WebView
> provider is Chrome 124 (schema **v21**).

### 4. Deep link and start the loop

```bash
adb shell am start -a android.intent.action.VIEW \
  -d "roblox://navigation/account_unlock?user_id=<uid>"
# tap Continue on "Account locked" (≈ 505 750), accept the camera-permission dialog
# (desktop (1037,570) / in-screen accept_dialog() at (1030,570))
Start-ScheduledTask h9trk      # or: python autotrack.py --secs 300 --line 10
```
Then watch `C:\agent-work\fa\run.log` (stdout of autotrack): every line is
`instruction="…" asset=… row=… act=switch|hold|auto-zoom|auto-unzoom shot=…`,
with a per-event screenshot under `C:\agent-work\fa\dbg_<HHMMSS>\`.

### 5. Verify

```bash
python facelock_pipeline.py probe 10      # 200 + user object = unlocked
```
Only a `200` counts. "✓ Success" on the persona UI is a per-pose capture success, not a verdict.

---

## Failure signatures

| Symptom | Meaning / fix |
|---|---|
| `401 {"code":9002,"subcode":0,…}` body 82 | app sent **no** cookie → Cookies file unreadable (uid/owner) → `inj3.sh` uid fix |
| `401 {"code":9002,"subcode":1,…}` body 76 | app sent the cookie and it was rejected → token is dead → re-probe pool, use a live line |
| `403 moderated` + welcome screen + `Username: None` | cookie live but app never adopted it |
| `app-launch-info` → 200 for a moderated account | normal — means the app adopted the session (200 there ≠ cleared) |
| `429 Too Many Requests` on `start-liveness-verification` | per-egress-IP rate limit — rotate the relay upstream |
| grey "Get ready to take a picture…" preview | camera-permission dialog missed / WeCam not playing / Persona session not started |
| `SIGSEGV libvulkan_enc.so` | re-apply `vkdis.sh` bind-mount mask (lost on every boot) |
| white gate screen ("Let's make sure you're you — …") | tracker taps "Get started" (360 1200); it returns 3–8 s after nearly every pose Success |
| "Wrong account — QR is for a different account" | deep-link `user_id` must match the signed-in account |

---

## Notes learned on the way

- **Instructions are written for the viewer**: "turn left" means turn *your* head left — mapping from
  the prompt verb to the clip is direct.
- **Prompt read path**: `adb exec-out screencap` → crop `(0,640)-(720,800)` → 90×20 grey L1 against 5
  templates (`THRESH 0.065`); **tilt up/down confused with look left/right** on the sentence strip, so
  the last word is re-read from the word crop `(348,705)-(455,751)` (107×46; L1 separations 0.139 / 0.314).
  `toast_*` and `word_*` templates must be excluded from the pose template loader.
- **Toast**: template-match the pill band (`y 520`) with `toast_closer.png` / `toast_center.png`
  (370×46, `TM_CCOEFF_NORMED ≥ 0.65`); toast only selects the `_z` zoom twin.
- **Sticky assets**: the variant is chosen deterministically per `(uid, pose)` (`zlib.crc32`), not
  `random.choice` on every call — otherwise the clip flips between `_a`/`_b` every second.
- **Auto-zoom is two-way**: plain clip held > 18 s → `_z` twin; `_z` held > 45 s → back to plain;
  a Success clears the latch.
- **Confirm-frame**: after a class change wait 0.10 s and re-read before switching.
- **Never tap** shutter `(360,1130)` (HAL wedge) or switch-camera `(615,1160)` (resets the Persona
  prompt); orientation (180° flip) is baked into the clips.
- **One identity, glasses-free, whole head in the circle** — `identities/` is p09-only
  (Pointing'04 subject 09, ±45° look + center + tilt up/down + close-slow, each with `_z` twin).
- **Seam fix**: `BORDER_REFLECT_101` mirror padding + ±14 px feather + 10 px trim; otherwise the
  edge-replicated side band is visible in the preview.
- WeCam has **no API** — control is its `.wcp` playlist + `Ctrl+Shift+1…9` hotkeys (system-wide, so
  one emulator at a time) + copying a file over a playlist row's path then re-playing it.
- **WebView cookie DB v21** (18 columns, `meta` version 21) is the schema of the Chrome-124 WebView
  provider — the old v14 template doesn't apply to hoang9 anymore; `prepare` rebuilds v21 from the
  device's own file.
- 401/403/transport reference and the deep-link mechanics: see `facelock/INVESTIGATION.md` §1–§5.

---

## Open

- **No `200` yet.** The persona SDK flashes a per-pose "Success", then the **"Let's make sure you're
  you — move your face left and right to show both sides"** gate re-appears 3–8 s later (12 gates in
  40 events in the last full run) — the final verdict never arrives.
- `sweep.mp4` is pushed but not mapped to a prompt; `closer`/`sweep` heading templates do not exist.
- Multi-emulator camera source is unsolved (WeCam hotkeys are system-wide).
- WeCam playlist is not persisted across restarts; hwnds change every boot.
- Continuous crop/zoom interpolation (instead of discrete `_z` twin) and the state-machine render loop
  (Opus answer 14) are designed but not wired.
