# Captcha Solver — captcha-locked account rescue (branch `capcha-solver`)

The **captcha queue** is the set of ZeroFarm / W Service accounts stuck on Roblox's
`Join failed: Captcha V2 (403)` lock. Instead of paying a solver service (bonevn) per account, this
pipeline drives the real Roblox Android client inside LDPlayer 9 emulators on `hoang10` and completes
the join itself.

An account counts as **solved** the moment the client reports it is inside the experience (in-world):
- `holds = 0` → the join went through with no challenge shown at all
- `holds >= 1` → the press-and-hold challenge was cleared with the 20 s hold swipe

Both are "solved" — in-world is the only verdict.

---

## Pipeline

```
 dashboard API  http://192.168.100.106:5000/api/local/v1
        │  GET /accounts (locked + "captcha v2") · GET /credentials/list · POST /credentials/batch
        ▼
 capcha_pull.py           (desktop, tick 60 s)  →  capcha_outbox.txt ──scp──►  new_cookies.txt (hoang10)
        ▼
 20 × autojoin.py --watch   one per emulator   AJ_SERIAL = 127.0.0.1:5555 … 5593 (odd ports, 5555 + 2·idx)
        │  cookie → Roblox API check → agreements via API → Cookies DB injection → launch
        │  → deep link → logcat detect → (hold) → final: joined_world / auth_fail / gate_fail / no_play_dialog
        ▼
 autojoin_state.json  ──scp──►  desktop → auto_mark_solved.py → POST /api/local/v1/fixes
                                             note "autojoin joined_world", by "autojoin"
```

Every 60 s the puller also syncs `autojoin_state.json` back and prints a one-line summary:

```
locked=20 cand=20 need=0 new=0 outbox=224 | {'joined_world': 68, 'auth_fail': 112, 'no_play_dialog': 10, 'gate_fail': 3, 'login_fail': 1, 'queued': 35}
```

---

## Files

| File | Host | Role |
|---|---|---|
| `capcha_pull.py` | desktop | 60 s tick: locked accounts → creds batch → outbox → scp `new_cookies.txt`; pulls state back |
| `autojoin.py` | hoang10 | per-emulator worker: cookie inject, launch, deep link, logcat, hold, state, VPN rotation; survives `new_cookies.txt` read races and per-account exceptions (never dies) |
| `auto_mark_solved.py` | desktop | every 5 min: marks new `joined_world` records as fixes on the dashboard |
| `pool_refill.py` | hoang10 | every 30 min: tops up the VPN Gate pool from the live list (never a one-time download) |
| `claim_clean.py` | hoang10 | removes orphan `*.claim` files whose account is not in the state |
| `spawn_watchers10.ps1` (= `spawn_watchers20.ps1`), `spawn_watchers.ps1`, `restart_workers.ps1` | hoang10 | kill + respawn the 20 `autojoin.py --watch` workers (hidden `Start-Process -WindowStyle Hidden`) |
| `run_autojoin.bat`, `run_autojoin_w1.bat` … `run_autojoin_w19.bat` | hoang10 | per-port launchers: 5555(w0) 5557(w1) 5561(w2) 5559(w3) 5563(w4) … 5573(w9), then straight 5575(w10) 5577(w11) … 5593(w19); logs `autojoin.log`, `autojoin_wN.log` |
| `deploy_rot2.ps1` | hoang10 | expands `vpnpool*.zip` → `vpn\pool`, installs manifest, resets rot idx |
| `reg_pool_task.ps1`, `reg_mark_task.ps1` | host / desktop | register the two scheduled tasks (`vpn-pool-refill`, `autojoin-auto-mark`) |
| `rot_logic_test.py` | hoang10 | unit test of `maybe_rotate()` on a fake serial (`127.0.0.1:5599`), stubs `rotate_vpn` |
| `vpn_rot_test.py` | hoang10 | live single rotation on one emulator |
| `rot_one.py <serial>` | hoang10 | manual rotation of one emulator: `py rot_one.py 127.0.0.1:5557` |

On hoang10 everything lives in `C:\px-signup\`:
`autojoin.py`, `new_cookies.txt`, `autojoin_state.json`, `autojoin_results.jsonl`, `claims/`,
`autojoin_out/` (screenshots), `vpn\pool\*.ovpn` + `vpn\pool\manifest.txt`, `vpn\rot_<port>.json`,
`vpn\rot_log.txt`, `vpn\pool_refill.log`, `platform-tools\adb.exe` (server on port **5038**).

---

## The dashboard API (how it works)

Base: `http://192.168.100.106:5000/api/local/v1`. Two keys — read from files, **never committed**:

| Header | Key file |
|---|---|
| `X-Local-Key` (reads) | `C:\Users\ADMIN\Desktop\local-api-key.txt` |
| `X-Action-Key` (fix writes) | `Eldorado Uploader\zp env\dashboard-action-api-key.txt` |

### Reads used by `capcha_pull.py`

- `GET /accounts?source=zerofarm&limit=5000`
  → `{"accounts":[{username, status, status_detail, sold, banned, zf_id, folder, game, snapshot_age_s, ...}]}`
  Locked filter: `status == "locked"` and `"captcha v2" in status_detail` and not banned / sold.
- `GET /accounts?source=wservice&limit=5000`
  → same shape. Filter: `"captcha" in status` or `"captcha" in status_detail`, not banned / sold.
- `GET /credentials/list?source=zerofarm|wservice`
  → `{"accounts":[{username, has_password, has_cookie, zf_id, source}]}` — keep only
  `has_password && has_cookie`.
- `POST /credentials/batch {"names":[...]}` (≤ 50 per call)
  → `{"accounts":[{username, cookie, ...}], "missing":[...]}`.
  A usable cookie is a single line containing `_|WARNING` (no `\n` / `\t`); it is appended to the
  outbox as `Name:<cookie>` and becomes one line of `new_cookies.txt`.

### Writes used by `auto_mark_solved.py` (same request as `eldorado/mark_fixed.py add`)

- `POST /fixes  {"accounts":[...], "note":"autojoin joined_world", "by":"autojoin"}`
  → one row per account: `{account, status, fix_id}`. `status: "pending"` = accepted and queued for the
  dashboard fix worker; `not_on_farm` / `unknown_account` = refused (not retried, stored as-is).
  `fix_id` is recorded in `auto_marked.json` so the same account is never posted twice.
- `GET /fixes?limit=N` / `?state=...` / `?account=...`
  → `{"ok":..., "fixes":[{fix_id, username, source, state, detail, by, note, requested_at, acted_at,
  followup_state, followup_detail, ...}]}` — read back to verify a filed fix.
  A typical verdict for our accounts: `state: done`, detail
  `not locked: running at the snapshot -- nothing to clear` — because the account is already in-game
  by the time the fix worker looks.

```bash
# locked accounts
curl -s -H "X-Local-Key: $KEY" \
  "http://192.168.100.106:5000/api/local/v1/accounts?source=zerofarm&limit=50" \
  | jq '.accounts[] | select(.status=="locked")'

# file a fix (what auto_mark_solved.py does)
curl -s -H "X-Action-Key: $AKEY" -H "Content-Type: application/json" \
  -d '{"accounts":["Name1"],"note":"autojoin joined_world","by":"autojoin"}' \
  http://192.168.100.106:5000/api/local/v1/fixes
```

### Roblox-side APIs used inside `autojoin.py`

- `GET https://users.roblox.com/v1/users/authenticated` (Cookie: `.ROBLOSECURITY=…`,
  UA `Roblox/WinInet`) → 200 `{name, id}` or an error message. `403 User is moderated` becomes
  `final: auth_fail` immediately — no emulator time is wasted.
- `GET/POST https://apis.roblox.com/user-agreements/v1/agreements-resolution/app` + `/acceptances`
  (retry with `X-CSRF-TOKEN` on 403) → accepts the "Updated Agreements" dialog **via API** before the
  app launches; `rec["agr"]` logs e.g. `post200 left0`.
- Deep link: `roblox://experiences/start?placeId=920587237` (Adopt Me), opened with
  `adb shell am start -a android.intent.action.VIEW -d <DEEP> -p com.roblox.client`.

---

## Staying off coordinates

Rule: **no screen-and-tap navigation.** Every step is API / file / logcat driven. Only one raw
coordinate gesture remains — the captcha hold swipe (plus the OpenVPN app's own import flow and a few
dialog-recovery fallbacks).

| Need | Instead of tapping | How it is done |
|---|---|---|
| launch the app | launcher icon | `adb shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1` |
| open Adopt Me | browse the UI | deep link intent `am start -a android.intent.action.VIEW -d roblox://experiences/start?placeId=920587237 -p com.roblox.client` |
| login | typing user/pass | inject `.ROBLOSECURITY` into `/data/data/com.roblox.client/app_webview/Default/Cookies` (copied from template `rbx_Cookies_orig`), push as root, `chown 10028:10028`, `chmod 600` |
| verify who is logged in | read the screen | `su 0 cat files/appData/LocalStorage/appStorage.json` → compare `"Username"` to the account name (polled up to ~117 s: a slow VPN exit makes the app finish signing in late); mismatch → `login_fail` |
| "Updated Agreements" dialog | tap I Agree | `accept_agreements()` API call before launch; `agree_dialog()` + tap (576,602) only as fallback |
| did the join start? | OCR a screenshot | `adb shell logcat -d -t 400` → `JOIN_RE = /Joining game\|Entered play\|Connection accepted/`, `CHAL_RE = /challeng\|status:40[0-9]\|Join Error/i` |
| did we land in-world? | pixel-hunt the Play button | screenshot **booleans only**: `play_dialog_visible()` = green mean over (560–640, 580–625); `consent_visible` = white-ratio bands; `disconnected_dialog` = white band + dark header; `webview_closable` = light header; `challenge_ready` = dark button band (b 60–200, b > g) |
| who processes which account | DB lock / queue service | `try_claim()` = `open("claims/<name>.claim","x")` (O_EXCL); `save_rec()` = `.lock` spin + tmp + `os.replace`; `claim_clean.py` removes orphan claims |
| exit IP | — | `adb shell curl -s --max-time 12 https://api.ipify.org` |
| "Disconnected … (273)" dialog | (fallback tap only) | detected by pixel booleans → tap Reconnect (822,534) |

Coordinate exceptions (fixed LDPlayer 1280×720 geometry):

- **Captcha hold** — `input swipe 636 256 646 256 20000` (20 s). Before holding: wait for
  `challenge_ready()` (≤ 60 s); after: logcat ≤ 90 s for `JOIN_RE`. If not joined — tap X (50,46),
  re-open the deep link, retry, up to 6 holds. After 6 → `gate_fail`.
- **OpenVPN import / rotate chain** — `1047,99 → 150,507 → 150,290 → 86,670 → 1230,95 → 80,305 → 940,610`
  (menu → import from file → Downloads → `dev.ovpn` → OK → accept → profile row → Connect → VPN
  confirm dialog). App UI, unavoidable, once per rotation.
- **Dialog fallbacks** — I Agree (576,602), Reconnect (822,534), challenge X (50,46),
  cookie consent (851,583), webview X (45,46).

---

## VPN egress, pool, rotation, auto-refill

Each emulator runs **OpenVPN for Android** (`de.blinkt.openvpn`, F-Droid
`de.blinkt.openvpn_212.apk`) — no proxies: `settings put global http_proxy :0`, the old
`relay_aw` processes and ports 18081–18083 are retired. Each emulator has its **own** exit IP; the
host's own IP is never allowed as a device IP.

### Pool layout (`C:\px-signup\vpn\pool\`)

- `<name>.ovpn` — VPN Gate configs with the plain `#auth-user-pass` line replaced by an inline
  block (`<auth-user-pass>` / `vpn` / `vpn` / `</auth-user-pass>`) — VPNGate's public credentials,
  needed because the profile must connect without an auth prompt.
- `manifest.txt` — one line per config: `<file> <host> <ip> <port> <cc> <speed_mbps>` (autojoin
  requires ≥ 6 fields). Workers read it **fresh** at every rotation, so new entries are live without a
  restart.
- **Excluded: `public-vpn-*` hosts** — they NAT many clients to one shared egress IP
  (`219.100.37.244` collision produced `gate_fail`) and some volunteers give `AUTH_FAILED` / TCP
  timeouts.

### Rotation (`autojoin.py`)

- `AJ_ROTATE_EVERY` (default **3**): after 3 `joined_world` on an emulator → `maybe_rotate()` →
  `rotate_vpn(reason)`.
- Health trigger: **2 consecutive `gate_fail` or `login_fail`** → rotate too (bad egress; a dead VPN shows
  as the app never finishing sign-in, i.e. repeated `login_fail`).
- `rotate_vpn()` steps: `am force-stop de.blinkt.openvpn` → poll `adb get-state == device` (adb
  detaches during the switch, ≤ 30 s) → **wipe the profile store** (`su 0 cp vpnlist_empty.xml
  /data/data/de.blinkt.openvpn/shared_prefs/VPNList.xml`, `chown u0_a26:u0_a26`, `rm files/*.cp`,
  `rm /sdcard/Download/*.ovpn`) → push `pool\<next>.ovpn` as `/sdcard/Download/dev.ovpn` → tap the
  import→connect chain → poll `api.ipify.org` (12 × 3 s) → new IP must be ≠ host **and** ≠ any other
  emulator's IP → save `rot_<port>.json` `{idx, host, ip, ts, reason, joined_since, gate_streak}`
  and append `vpn\rot_log.txt`.
- Dead candidates are auto-skipped: up to 12 tries per rotation, ~40 s each.
- `rec["ip"]` and `rec["vpn"]` on every account record → accounts-per-IP is auditable.
- Caveat: a host reboot does **not** auto-reconnect the VPN — open the app and tap the profile again
  on each device (or let the first rotation do it).

### Auto-refill — never a one-time download

VPN Gate only publishes ~100 live servers at a time and the list turns over every 1–2 h
(95/98 hostnames changed between two fetches 20 min apart), so any manual download goes stale
immediately. `pool_refill.py` runs on hoang10 from the scheduled task **`vpn-pool-refill` every 30 min**
(and once at deploy time):

1. `GET https://www.vpngate.net/api/iphone/` — CSV, header is line 1 and starts with `#HostName`
   (`hdr[0].lstrip('#')`, data rows have ≥ 15 columns).
2. Skip `public-vpn-*`, the `SKIP` set (hosts currently in use) and every hostname already in
   `manifest.txt`.
3. base64-decode `OpenVPN_ConfigData_Base64` → inline auth → write `r<ts>_<host>.ovpn` → append the
   manifest line.
4. Log `refill: rows=.. added=.. manifest=..` to `vpn\pool_refill.log` (a quiet run logs `added=0`).

Deploy trace: first run `rows=99 added=20 manifest=180` — pool went 160 → 180 without anyone asking.
Runway: one server per 3 joined accounts per emulator → 180 entries ≈ 540 joined accounts before the
pool wraps, while the refill keeps extending it in the background.

---

## Result taxonomy (`autojoin_state.json`)

Each account: `{ts, name, final, tries, w, ip, vpn, auth, uid, agr, login, first, holds, shots, ...}`

| final | meaning | retry? |
|---|---|---|
| `joined_world` | in the experience — **solved** (holds 0 = no challenge, ≥1 = hold cleared) | no |
| `auth_fail` | cookie rejected — most often `403 User is moderated` | no (IP rotation can't fix it) |
| `gate_fail` | challenge not cleared in ≤ 6 holds | up to `MAX_TRIES = 3`; streak 2 rotates VPN |
| `no_play_dialog` | joined but the saved-game "Play" dialog didn't show ≤ 180 s | up to `MAX_TRIES = 3` |
| `login_fail` | `appStorage.json` username ≠ account name after the slow-login wait (~117 s) — typically a dead/slow VPN exit | up to `MAX_TRIES = 3`; streak 2 rotates VPN |

The state dict is shared by 10 parallel workers via `claims/` + lock file; `save_rec` writes atomically
(tmp + replace). `python autojoin.py --watch` loops forever: read creds → newest-first
(`reversed(read_creds())` so a freshly locked account is picked up before the backlog) → claim →
process → save.

---

## Runbook

On hoang10 (ssh `ADMIN@100.115.116.16`):

```powershell
# adb server (port 5038) must be started detached, then connect the emulators
# 20 instances: leidian0..leidian19 → 127.0.0.1:5555, 5557, … 5593 (port = 5555 + 2·idx)
foreach ($p in 5555..5593) { if ($p % 2) { & C:\px-signup\platform-tools\adb.exe -P 5038 connect ('127.0.0.1:' + $p) } }

# start / restart all 20 autojoin workers (detached — run through schtasks so it survives the ssh session)
schtasks /create /tn startw10 /tr "powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\spawn_watchers10.ps1" /sc once /st 00:00 /it /f
schtasks /run /tn startw10
powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\check_workers20.ps1   # expect count=20
```

On the desktop:

```bat
py -3 capcha_pull.py            :: the 60 s puller + state sync (long running, pid ~ forever)
py -3 auto_mark_solved.py --dry :: see what would be marked; without --dry → one tick (task runs it every 5 min)
```

Checks:

- `capcha_pull.log` last line: `locked=.. cand=.. need=0 new=0 outbox=.. | {...counts}`
- `auto_mark.log`: `marked N: {'pending': k}` (accepted fixes) / `not_on_farm`
- `vpn\rot_log.txt`: `HH:MM:SS <serial> <host> -> <ip> <hostip> (<reason>)`
- per-device IP: `adb -s 127.0.0.1:5555 shell curl -s https://api.ipify.org` (must be distinct, ≠ host)

**After a host reboot:** adb connect → `settings get global http_proxy` must be `:0` → open the
OpenVPN app and tap the profile on each device (VPN does not auto-reconnect) → in-device ipify
distinct and ≠ host → `restart_workers.ps1`.

### Scaling to 10 emulators (done 2026-12-17)

- `ldconsole copy --name leidian<N> --from 3` clones a configured instance (Roblox + OpenVPN + their
  data come along; fresh android_id/IMEI/MAC are generated per clone). Ports: index i → 5555 + 2·i.
- A clone inherits the source's VPN profile → it boots on the **same exit IP** as the source.
  Rotate every new device to its own server before starting its worker (`rot_one.py 127.0.0.1:<port>`).
- The pristine `leidian2` had never granted OpenVPN's file permission → the "Allow … photos/media/files"
  dialog blocked the import taps; one `input tap 824 500` fixes it. It also carried an old Roblox
  (2.749.1427) — update it with `adb -s 127.0.0.1:5559 install -r C:\px-signup\roblox_latest.apk`
  (→ 2.750.2046) or the deep-link flow never reaches a challenge/join.
- `SERIALS` in `autojoin.py` must list all 10 serials — it is the collision guard for rotation.
- Seed `vpn\rot_<port>.json` with disjoint `{"idx": N}` so parallel rotations walk different parts of
  the pool. The first pool entries can be stale (VPNGate `AUTH_FAILED`); `rotate_vpn()` now TCP-checks
  each candidate (skips dead servers in ~4 s) and persists `idx` even when a rotation fails.
- Launch the emulators (and the workers) through a scheduled task (`schtasks /create … /it` + `/run`):
  `ldconsole launch` called from an ssh session fails silently, and ssh-launched workers die when that
  ssh session closes.
- Verify: `check_workers.ps1` → `count=10`; `devip10.ps1` → 10 distinct IPs, none = host.

### Scaling to 20 emulators (done 2026-12-17 ~11:40)

Same recipe, 10 more clones (`leidian10` … `leidian19` → ports 5575 … 5593):

- `clone20.ps1` — `ldconsole copy --name leidian10..19 --from 3` (~5 s each, 3.6 GB per VM); host disk 371 GB free.
- `boot20.ps1` — `ldconsole launch --index 10..19` via `/it` task, 60 s settle, `adb connect 127.0.0.1:5575..5593`
  (`adb devices` can show `offline` for the first ~90 s after a clone's first boot — reconnect and re-check
  `getprop sys.boot_completed` before touching the device).
- Clones inherit OpenVPN + Roblox 2.750.2046 + their data → verified (`chknew.ps1`: boot=1, both packages, proxy `:0`).
- `seed20.ps1` — `rot_<port>.json` `{"idx": 200 + 10·(i-10)}` → 5575:200, 5577:210, … 5593:290 (pool 432 at the time;
  `vpn-pool-refill` keeps adding → re-seed any time only to spread parallel walks).
- `rotnew10.ps1` — parallel `rot_one.py` for the 10 new serials (hidden, `rotn_<port>.txt/.err`).
  **2 of 10 failed the first pass**: 5577 looped into TLS-timeout servers; 5583's OpenVPN ended up a
  zombie (screencap returned 0 bytes, no UI) → `ldconsole reboot --index 14` (index = (port−5555)/2 →
  `reboot14.ps1`) then a single `rotretry.ps1 127.0.0.1:5583` fixed it.
  (Note: index 13 = port 5581, NOT 5583 — a wrong index reboots another device's VPN; its OpenVPN
  reconnects by itself after a reboot, but re-verify the IP list after any reboot.)
- A worker fleet may be respawned at any moment by `wd10` (SYSTEM watchdog, every 15 min, restarts all when
  count=0) → **disable `wd10` (`schtasks /change /tn wd10 /disable`) before stopping workers for maintenance**,
  re-enable after `startw10`.
- After ~20 min of runtime several of the fresh clones' VPN tunnels die (curl → empty / host IP):
  `devip20.ps1` shows blanks; simply re-run `rot_one.py` for those serials in parallel (`rotr8.ps1`).
  **The `others` collision scan is `dev_ip()` per serial — it returns "" when a device is mid-rotation or
  saturated, so duplicates DO slip through** → always finish with a `diag20b.ps1` sweep and check 20 unique IPs.
- `SERIALS` in `autojoin.py` extended to 20; `gen_bats20.py` → `run_autojoin_w10..w19.bat`;
  `spawn_watchers10.ps1` (= `spawn_watchers20.ps1`) spawns all 20; `check_workers20.ps1` / `devip20.ps1`.
- Host load at 20 emulators: load average ~90 % on 72 threads (10 emulators ~50 %), RAM 50+ GB free.
  **Throughput is CPU-bound — expect no linear gain over 10 emulators** (10 was 24/hr vs 33/hr at 3).

## 24/7 self-heal

The fleet is kept alive by two 5-min `/it` tasks (hidden PowerShell) plus the existing 15-min watchdog.

**`heal20.ps1`** — task `heal20` on the solver host (`/sc minute /mo 5 /it`, hidden). One line per run in
`heal20.log`: `dev=20/20 fixed= repair= workers= pool= stAge=` (age of `autojoin_state.json` in minutes).
1. `adb -P 5038 start-server`, re-read `adb devices`; every missing/offline `127.0.0.1:55xx` gets an
   `adb connect` first (`fixed=`).
2. Still not `device` → two-strike timer in `heal20_state.txt` (`serial=epoch`). If a serial has been bad
   for ≥ 4 min (2 ticks) → `ldconsole reboot --index i` **and** `ldconsole launch --index i`
   (`repair=i:port`). The 2-tick wait is deliberate: a worker's own VPN rotation drops the serial for a
   few seconds (force-stop) and must not trigger a reboot.
3. `autojoin.py` process count < 20 → `schtasks /run /tn startw10` (respawns all 20), throttled to one
   restart per 10 min via `heal20_wlast.txt`.
4. `vpn/pool/manifest.txt` < 150 lines → `schtasks /run /tn vpn-pool-refill`.
5. `watchdog10.ps1` (task `wd10`, 15 min) is the same worker check: now `count < 20` (was `== 0`).

**`heal_pull.ps1`** — task `heal_pull` on the desktop (5 min, hidden), log `heal_pull.log`:
- `capcha_pull.py` not running → start `python.exe "…\roblox-account-checker\capcha_pull.py"` hidden.
- its log silent ≥ 15 min (ticks are ~63 s) → kill + restart.
- `autojoin-auto-mark` task has not fired in 20 min → `schtasks /run /tn autojoin-auto-mark`.

**Failure this guards against (2026-12-17 ~21:53):** the adb server lost every `127.0.0.1:55xx` serial
(devices showed as `emulator-5556…5584`). Workers' `adb -s 127.0.0.1:555x` → "device not found" →
`login: none` → `login_fail` loops with 0 joins for ~2 h. `adb connect` restored 19/20; leidian0's adb
port refused (dead) → `ldconsole reboot --index 0` fixed it.

**Host reboot (observed 2026-12-18 00:08):** the host hard-reset at 23:54 (event 6008 "previous system
shutdown was unexpected"; no 1074 / no BugCheck) and the console session came back logged-on at 00:09
(`quser` — so auto-sign-in does work in practice despite `AutoAdminLogon=0` in the registry read).
`heal20` then did the whole recovery alone: 00:11 `dev=0/20 workers=0 ->startw10` · 00:16 `repair=` all 20
(`reboot --index i` + `launch --index i`) · 00:21 `dev=19/20 fixed=… repair=15:5585` · 00:26 `dev=20/20`.
The host has reset like this five times in four days (12-13 23:55, 12-14 00:12, 12-15 15:42, 12-16 19:23,
12-17 23:54) — always unexpected, never a clean 1074. That is the power/hypervisor side of the rental box,
not fixable from inside; the heal layer is what makes it survivable.

**Crash side-effects — state corruption (fixed):** a crash can catch `save_state()` mid-write and leave
`autojoin_state.json` truncated; `load_state()` then returns `{}` and workers rewrite the ledger from
scratch (it went 554 → 10 records after the 00:08 reboot). Fix: `save_state()` now writes
`autojoin_state.json.tmp` and `os.replace()`s it (atomic), and the ledger was restored by merging the
last good scp copy with the post-reboot records. `claim_clean_old.py` removes claim files with no state
record older than 2 min (orphans from crashes / killed workers) without touching fresh in-flight claims.
App-level crashes seen in the Application log: `adb.exe` faulting in `ucrtbase.dll` (5× on 12-14,
3× at 22:02 on 12-17 + 1 at 00:16 on 12-18) and `Ld9BoxHeadless.exe`/`dnplayer.exe` in
`libOpenglRender.dll`/`dnplycore.dll` (mostly 12-14/15; one `Ld9BoxHeadless` KERNELBASE crash at 22:02:40
on 12-17 — same minute as the adb serial loss).

**Second ledger loss (05:51 reboot, fixed ~10:15) — the concurrency race:** even with atomic save the
ledger went 691 → 51 again after the 05:29:04 unexpected shutdown (boot 05:51:05). Cause: `load_state()`
used to return `{}` on ANY exception — worker logs show `PermissionError: [WinError 5] Access is denied:
…autojoin_state.json.tmp -> …autojoin_state.json` (w11, w17, w2) when a reader is mid-read during
another worker's `os.replace` — so one worker's `save_rec` wrote a one-record ledger and everyone
followed. Fixes in `autojoin.py`: `load_state()` retries 30 × 0.2 s then raises (never `{}`);
`save_state()` writes a per-PID `.tmp` and retries `os.replace` 50 × 0.2 s; `save_rec()` steals a stale
(> 120 s) `.lock` and raises when the lock stays busy. The ledger is rebuildable from the append-only
`autojoin_results.jsonl` (last-wins per name) — `merge_state.py` rebuilt 691 records (350 joined) after
this loss. Also note `adb.exe` crashed 4× at 05:54:07 during the heal20 reconnect burst (harmless).

**Third outage class (12-18 13:07–14:25) — stale `.claim` starvation (fixed same day):** the fleet went
idle for ~70 min with adb healthy 20/20 and workers alive (py-spy: 15/20 in `main` `time.sleep(5)`).
Cause: 53 `.claim` files left behind by workers that died between claim and record, for accounts still
retry-eligible (`final` ∈ {`gate_fail`,`no_play_dialog`,`login_fail`} and `tries` < 3). `try_claim()`
refuses any account whose `.claim` exists, so every worker starved while work was queued.
Fixes: (a) `claim_clean_retry.py` (retry-eligible + mtime > 45 min → delete; in-flight untouched) now
runs from `heal20` every 5 min (`cc=` field in heal20.log); (b) `try_claim()` steals claims older than
`CLAIM_STALE` = 3600 s; (c) the bookkeeping block after `process()` is wrapped in try/except and removes
the claim on any error; (d) `claim_flush.py` clears unfinalised claims after a planned worker restart
(claims of `joined_world`/`auth_fail` records are kept).
**ANR dialog:** "System UI isn't responding" (Android ANR on System UI) sits above the challenge and
swallows the 20 s hold swipe → 6 hold attempts → `gate_fail` → another rotation. `anr_dismiss()` runs in
the challenge-wait loop: `dumpsys window windows | grep mCurrentFocus` contains
"Application Not Responding" → `input tap 430 484` (the "Wait" row, 1280×720). Manual sweep: `anrclear.ps1`.
**Tunnel health guard `ipguard.py`** (called from `heal20`, log field `ig=`): reads `dev_ip()` for all 20,
flags `dead` (empty), `host` (exit == `host_ip()`) and `dup` (two emulators on one exit), and rotates up
to 1 flagged emulator per tick via `rot_one.py`. `host_ip()` is no longer cached — the host uplink is a
dynamic residential IP (it changed 171.237.57.5 → 171.224.189.116 on 12-18, which made 5 emulators whose
tunnels had dropped all exit on the host IP and look like "duplicates"). `rotate_vpn()` now skips a
candidate whose IP is the host IP or already in `used_ips()` (from the other 19 `vpn/rot_*.json`), and
uses `used_ips()` instead of 19 `dev_ip()` calls for the collision check. `ipguard` now skips
`busy_serials()` (claim mtime < 20 min, serial read from the claim body) and the worker itself has a
tunnel guard before every `process()`: `dev_ip()` empty or == `host_ip()` → `rotate_vpn("tunnel-guard")`
(log line `tunnel guard: ip=… -> rotate`), and the claim is dropped if the rotation fails.

**Fourth outage class (12-19 04:31–14:57) — state zero-filled by the host reset (fixed same day):**
the host hard-reset again at 04:31:12 (event 6008; boot 05:05:59, the 7th unexpected reset since 12-13)
and `autojoin_state.json` came back as 403,792 NUL bytes. Every worker then died at startup:
`RuntimeError: state unreadable: JSONDecodeError('Expecting value: line 1 column 1 (char 0)')` at
`autojoin.py:695 -> load_state()` — while `heal20` kept re-running `startw10` (throttled 10 min) and
printing `workers=20` (they were alive for ~1 s), and `claim_clean_retry.py` crashed on the same file
(`cc=` empty; claims piled up to 934). Nothing wrote a record for 10 h (`stAge=593m` was printed every
tick but nothing acted on it). Recovery: `autojoin_results.jsonl` was intact (3448 records, 0 bad lines
→ 1018 accounts last-wins: joined 587, auth_fail 351, gate_fail 43, login_fail 18, no_play 19) →
`rebuild_state.py` rewrote the state → `claim_flush.py` (flushed 13, kept 947) → `schtasks /run /tn
startw10`. Guard added: `state_guard.py` runs from `heal20` every tick (`sg=` field in heal20.log):
`json.load` of the state fails → rebuild from `autojoin_results.jsonl` (`STATE rebuilt N`) else
`STATE ok`. Also the 12-19 reboot left 12/20 tunnels dead or on the host IP (host IP now
27.66.74.58) — the worker tunnel guards and `ipguard` rotated them back up over the next ticks.

## Do not

- Do not `adb reboot`; do not `ldconsole modify` (it strips `basicSettings.adbDebug`).
- Never commit `new_cookies.txt`, `capcha_outbox.txt`, `autojoin_state.json`, `auto_marked.json`,
  API key files, VPN `.ovpn` files (they embed the VPNGate auth block) or `*.png` shots.
- Do not add `public-vpn-*` to the pool; do not expect IP rotation to fix `403 User is moderated`.
- Read-only against the dashboard: only `POST /fixes` writes (the mark-solved record); nothing here
  touches bonevn, budgets or the done-list.
