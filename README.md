# PX Signup Automation

> **Captcha-locked rescue pipeline (branch `capcha-solver`)** — LDPlayer emulators + per-emulator
> OpenVPN egress, dashboard local API, coordinate-free join flow: see
> [docs/CAPTCHA-SOLVER.md](docs/CAPTCHA-SOLVER.md).

Creates accounts on PerimeterX-protected signup pages (verified on Roblox) using:

- a **WebView2 host** — the real Edge engine on Windows, with proxy support and CDP on port 9225
- **solver-minted PX cookies** — `_px3/_pxvid/pxcts` from a PerimeterX solver API (Halva)
- **100% OS-level input** — every click and keystroke goes through Win32 `SendInput`
  (`win32_input.py`), because PX scores CDP-dispatched input as synthetic and answers
  `403 Challenge is required`
- **cookie-only verdicts** — the account exists only when `.ROBLOSECURITY` appears
  (httpOnly, read via CDP `Network.getCookies`), checked after every final step
- **retry pattern** — a refused submit keeps the form alive; wait ~15 s, click again

## Files

| File | Role |
|---|---|
| `webview2_host.py` | WinForms + CoreWebView2 host: proxy auth, app UA, CDP port 9225, `host_cmd.txt` channel |
| `wv2_driver.py` | Signup driver: mint → plant cookies → detect build → fill via OS input → submit → cookie verdict |
| `win32_input.py` | Reusable SendInput module: eased mouse, unicode typing, keys, DPI-aware CDP→screen mapping |
| `px_solver.py` | Provider-agnostic PX cookie solver (halva / capzy / solvehub) |

## Requirements

- Windows with the WebView2 runtime (Edge >= 157)
- `py -3 -m pip install -r requirements-signup.txt`

## Environment

```
PX_SOLVER_KEY=...               # Halva API key (https://halva.life/dashboard)
WV2_PROXY=http://USER:PASS@HOST:PORT   # unset = direct connection
WV2_PROFILE=C:\...\wv2_p1              # optional: separate profile per roll
```

## Run

```bat
:: 1. host
set WV2_PROXY=http://USER:PASS@HOST:PORT
py -3 -u webview2_host.py

:: 2. driver (second terminal)
py -3 -u wv2_driver.py
```

Success writes `user:pass:.ROBLOSECURITY=<cookie>` to `created.txt` and the cookie
to `rob_cookie.txt` (both git-ignored). Verify with:

```
curl -H "Cookie: .ROBLOSECURITY=<cookie>" https://users.roblox.com/v1/users/authenticated
```

## Notes

- The Roblox desktop-app UA gets a stub page that never hydrates; the driver renders
  the form under a plain Chrome UA and flips to the app identity just before submit.
- Two A/B builds exist: `classic` (native `<select>`, `#signup-password`, `Sign Up`)
  and `wizard` (`#signup-v2-password`, `Continue` / `Add password`, passkey dialog).
  The driver detects at runtime.
- Accounts created on one exit IP are linkable; rotate proxies between accounts.
- Never commit keys, proxies or cookies — `.gitignore` covers them.
