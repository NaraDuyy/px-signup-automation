# VM Chrome findings — why the VM kept getting PX (2026-12-22)

Question: host + normal Chrome 159 + OS input → accounts; every VM cell → PX
(WebView2 UDF 159, WebView2 CDP, WebView2 OS, Chrome-for-Testing 161 OS).
Browser *product vs build* was ruled out with CfT 161 (OS input, same journey) → still PX.
This note closes the gap: **the VM is fine — the browser build is not the real Chrome.**

## Result matrix (after this round)

| cell | OS input (`SendInput`) | CDP input (`Input.dispatch*`) |
|---|---|---|
| host, Google Chrome 159.0.8154.108 | accounts 4/4 | PX (earlier sweeps) |
| VM, WebView2 runtime 159.0.4402.72 | PX 5/5 | PX 10/10 |
| VM, Chrome for Testing 161.0.8219.4 | PX 2/2 | — |
| **VM, Google Chrome 159 (copy of the host build)** | **account `IroRin_1737`** | **account `AkiSakura_7085`** |

Both VM accounts API-verified:
`IroRin_1737` id `12262628926`, `AkiSakura_7085` id `12262652382` (2026-12-22).

⇒ The blocker was **the browser build**: WebView2 (Edge brands) and Chrome-for-Testing
(UA-CH brands = `Chromium`, no `Google Chrome` brand, "Chrome for Testing" infobar).
A normal Chrome 159 installed in the VM passes with both input transports.

## Steps that got there

1. **Fingerprint diff (host Chrome 159 vs VM CfT 161)** — `fp_probe.js` / `hostfp.py` / `zfp*.py`.
   VM had **no WebGL** (`getContext('webgl')` → null). Chrome's `chrome://gpu` says webgl `disabled_off`,
   renderer `Microsoft Basic Render Driver`.
2. **3D acceleration** — `VBoxManage modifyvm wv2-1 --accelerate3d on` (power-cycled), adapter became
   VirtualBox Graphics Adapter WDDM. Chrome's GPU process then **crashes** (exit 34) on the Roblox page
   → WebGL still null.
3. **SwiftShader flags** — `--use-angle=swiftshader --enable-unsafe-swiftshader` → WebGL works
   (`ANGLE (Google, Vulkan 1.3.0 (SwiftShader Device (Subzero) …))`). Kept as `EXTRA_FLAGS` in the
   VM launchers (**not** the discriminator: host controls with the same flags still make accounts).
4. **Host controls with the same script** (`host_os_run.py`, `HOST_SW=1` for SwiftShader flags):
   - deep link `/createaccount` + OS → **PX** (even on the host — the entry path matters);
   - home → 45–70 s dwell → Sign in → Create one → **account `YukiRin_9721`**;
   - same + SwiftShader flags → **account `YunaMori_4655`**.
5. **CfT 161, organic entry, OS** → PX 144 s. So "real Chrome build in the VM" was still untested.
6. **Normal Chrome in the VM**: the standalone installer cannot finish (guest firewall blocks the
   Google updater; silent install also needs elevation; `run_inst2.vbs` + UAC `Yes` → it just exits).
   Workaround: zipped the host's `Chrome/Application` (159.0.8154.108) and extracted it to
   `C:\Users\ADMIN\gc159` (user-writable; `tar -xf` from the shared folder). Guest firewall stayed closed.
7. **VM, Chrome 159, organic entry**:
   - OS input → `IroRin_1737` (123.7 s, classic layout);
   - CDP input → `AkiSakura_7085` (176.2 s, classic layout).

## What is required (recipe)

- **Google Chrome** (normal install/build), not WebView2, not Chrome for Testing.
- **Organic entry**: `https://www.roblox.com/` → dwell 45–70 s (random moves, occasional wheel) →
  Sign in → Create one → `/createaccount`. Deep-linking `/createaccount` gets PX on the host too.
- VM launcher: `--user-data-dir=<fresh>` `--proxy-server=http://127.0.0.1:<relay>` `--window-size=1280,900`
  `--remote-debugging-port=9225` + `EXTRA_FLAGS` (swiftshader) + home URL; relay = `authproxy.py`.
- Layout can be classic or wizard (both layouts produced accounts); `stable_form()` waits for layout to
  hold 3.5 s before filling; post-render recalibration (`hdr=87` for Chrome 159, `143` for CfT infobar).

## Files → `host_organic/`

| file | what |
|---|---|
| `wv2_os_cft.py` | VM OS-level loop: organic entry (`WV2_ORGANIC=1`), `EXTRA_FLAGS` (swiftshader), `WV2_CHROME` override (real Chrome path), layout-aware journey, PX-skip / unknown-error rest |
| `wv2_cdp_159.py` | same journey driven by CDP input (`Input.dispatch*`) on Chrome 159 in the VM |
| `host_os_run.py` | host control harness (host Chrome 159 + relay 8916); `HOST_SW=1` adds swiftshader flags |
| `fp_probe.js`, `hostfp.py` | JS fingerprint probe + host capture (UA-CH, WebGL, screen, etc.) |

## 10-attempt CDP sweep in the VM (2026-12-22)

`wv2_cdp_159.py --attempts 10 --first-proxy 2` — Chrome 159, organic entry, CDP input, one proxy per attempt:

| # | proxy | user | layout | outcome | time |
|---|---|---|---|---|---|
| 1 | #3 `206.125.175.46` | TsukiNeko_3011 | — | `entry_fail` (no Sign In button) | 82.9 s |
| 2 | #4 `89.106.0.143` | KenHina_8887 | classic | **account** `12262719850` | 160.1 s |
| 3 | #5 `172.111.171.200` | KenNiji_3273 | wizard | **account** `12262741778` | 177.9 s |
| 4 | #6 `200.229.24.143` | YuiMori_704 | wizard | **account** `12262731678` | 198.6 s |
| 5 | #7 `200.229.24.253` | YuiHoshi_7868 | classic | **account** `12262759061` | 166.6 s |
| 6 | #8 `166.0.152.64` | IroHina_9277 | classic | **account** `12262785314` | 153.4 s |
| 7 | #9 `199.7.142.114` | EmiHoshi_2589 | wizard | `captcha` (PX) | 189.9 s |
| 8 | #10 `166.0.152.8` | MikaHina_8178 | wizard | cut off — host rebooted mid-attempt | — |
| 9–10 | #1, #2 | — | — | not run — all 10 proxies stopped answering after the reboot (connect timeout/refused, also from the host) | — |

**5 accounts / 7 completed attempts (71 %)**, all users-API verified. Both layouts succeed; the one
PX hit is a single wizard attempt (`/v2/captcha`). Sweep incomplete: the 3 remaining proxies need a
fresh lease.
