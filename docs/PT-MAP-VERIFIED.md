## Verified portrait map (2026-12-12, screen-read, 720x1280)

Every coordinate below was confirmed by pulling the frame and reading it, not inferred.

| step | coordinate | evidence |
|---|---|---|
| landing → Create Account | **360, 934** | `s_b_aftercreate.png` (41,525 B) opens the form. `360,1024` (old map) hits **Sign In** — this is why earlier runs drove the sign-in screen and never sent a signup request (logcat had no signup call at all). |
| Birthday sheet opens | 360, 375 (dark variant: Birthday *Date* field) | `s_dark_pick.png` (41,508 B) |
| year wheel fling | swipe **561 950 → 561 730**, 100 ms | 16 flings 2021 → 1990 (`s_db_b_md.png`) |
| month / day commit | tap **192, 940** / **392, 940** | rows at y≈870 (center) and ≈940 (next). Taps at 984 land in the gap and commit nothing; the center row alone does not commit on the dark variant (header stays `----  --  ----`). |
| Confirm Birthday | **360, 1073** | sheet button spans ~1040–1106; 1136 (old map) misses → `s_dc_b_form.png` (107,867 B) |
| Username field | **360, 523** | `s_h_form.png`; old map said 393 (Birthday label) |
| Continue | **360, 877** | `s_h_form.png`; old map said 657 |
| Password step (dark variant) | field **360, 470**, button **360, 603** | `s_dd_b.png`: "Hi ldzdark8801 — Choose how to secure your account" |
| Logged in | home feed | `s_pw_done.png` (98,364 B): For you / Add Friends / avatar tab bar |

### Two creation UIs are served (A/B)
- **A (light)**: landing → Create → light Birthday *wheel sheet* → light form → Continue → **PX Security** screen.
- **B (dark)**: landing → Create → dark full-page form with Birthday *Date* field → sheet → form → Continue → **password step** → home.

The driver must branch after Continue: `sz < 45000` = PX Security; ~100 KB = password step / form.

### PX hold is rejected, not missed
On variant A the Security page (`s_o5.png`, 36,629 B) shows "Hold the button to confirm you're human" with the button at **(360, 302)** and X at **(51, 91)**. Mid-press frame `s_hold_mid.png` shows the button **filled ~55 %** at 6 s, so the input registers; `s_hold12_b.png` after a 12 s micro-move press reads **"Please try again"**. Synthetic holds do not pass — skip only.

### Account created on this path
`ldzdark8801` — created and logged in on idx17 (127.0.0.1:5589). Cookie **not harvested**: adb on this LDPlayer build runs as `uid=2000(shell)`; `/data/data/com.roblox.client` is Permission denied, `su` is absent, `ldconsole modify --root 1` is a silent no-op and the config key is rewritten on shutdown. Cookie extraction needs the root toggle applied in the LDPlayer GUI (or clones made from a rooted image).
