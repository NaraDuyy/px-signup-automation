# Running N instances of a single-instance Direct3D app: guards, input channels, topologies, and diagnostics

## Reading your measurements first

Three things in your data narrow the problem before the ranked lists.

**Keyboard injection works when the pad is absent.** So the app accepts your delivery channel. The failure while the pad is present is a **mode gate**, not a channel the app can't hear. That already points toward cause (F) in the final list, not Raw Input filtering. The test in section 4 confirms it.

**"Different args → same count, new pid" is takeover, not refusal.** The second copy finds the first, makes it exit (IPC "quit" or TerminateProcess), then continues. Alternatively the exe is a stub that relaunches through a launcher. Check this in ProcMon's process tree: look at the parent of the new pid, which process wrote to which pipe or port just before the old pid exited, and the old pid's exit code. If a launcher or service is the parent, the guard lives in the launcher, and nothing you do to the app's own objects matters.

**The "clicks land two rows above" error is probably geometric, not semantic.** The usual causes are:
- **DPI virtualization mismatch.** The injector and the app have different DPI awareness, so GetWindowRect/ClientToScreen return scaled coordinates.
- **Absolute coordinates normalized to the wrong surface.** Without `MOUSEEVENTF_VIRTUALDESK`, 0–65535 maps to the *primary* monitor only.
- **Swap-chain stretch.** The swap chain's resolution differs from the client rect, and DXGI stretches it.

Test it: click at several y positions. If the error grows linearly with distance from the client origin, it's scale. If it's constant, it's an offset (non-client area) or a stale layout.

Separately, "one field never takes focus" is often **frame timing**. Engines that poll once per frame miss a down/up pair that arrives within one frame. Some also require a prior hover frame. Use this sequence: move, wait 2 frames, down, wait 2 frames, up.

---

## 1) Single-instance mechanisms: scope and what breaks them

Columns:
- **A** = second copy in a *different session*.
- **B** = *same session*, copied install directory plus a different %APPDATA%.

"Breaks" means the guard no longer sees the first instance.

| Rank (most common first) | Mechanism | Scope | A: other session | B: copy + %APPDATA% | What defeats it in practice |
|---|---|---|---|---|---|
| 1 | Named mutex, unprefixed or `Local\` | **Per-session** (`\Sessions\n\BaseNamedObjects`) | **Breaks** | Holds (unless the name embeds the install path or user SID) | Another session. Namespace virtualization (Sandboxie-style). Closing the handle in the running instance (intrusive; app may re-check). |
| 2 | FindWindow / FindWindowEx on a registered class or title | **Per-desktop** (therefore per-session) | **Breaks** | Holds | Another session. An alternate desktop (CreateDesktop) in the same session also breaks it, but only one desktop is the input desktop at a time. This, or the event in row 4, is most likely what "brings the existing window to front". |
| 3 | Named mutex `Global\` | **Machine-wide** | Holds | Holds | VM. A name derived from path or SID. Namespace virtualization. |
| 4 | Named event / semaphore | Same as mutex, by prefix | Local: breaks. Global: holds | Holds | Same as mutex. Usually the "activate first instance" doorbell rather than the guard itself. |
| 5 | Named pipe / ALPC (`ncalrpc`, `\RPC Control`) / TCP loopback port | **Machine-wide.** Pipes have *no* session separation. | **Holds** | Holds (unless the name or port is per-path) | VM, or config that changes the pipe name or port. This is the classic "survives sessions" guard and a likely takeover channel. |
| 6 | File lock in a per-user data directory | **Per-user path** on a machine-wide filesystem | Same user: holds. Different user: breaks. | **Often holds** (see note on %APPDATA% below) | A different user profile, or an app flag for its data directory if one exists. |
| 7 | DCOM / COM LocalServer, Running Object Table | Normally **per-session** (interactive-user activation, ROT per window station). Machine-wide if the AppID RunAs is a fixed user. | Usually breaks | Holds | Another session. |
| 8 | Memory-mapped file (named section) | Local: per-session. Global: machine-wide. Creating in `Global\` from session ≠ 0 needs SeCreateGlobalPrivilege. File-backed: behaves like a file lock. | Local: breaks | Holds | Same as mutex. |
| 9 | Job object | Named: same namespace rules as mutex. Rarely a guard itself; a launcher job with ActiveProcessLimit only constrains processes spawned into it. | Local: breaks | Holds | Launching outside the launcher. |
| — | Server-side single-login check (online account) | Global | Holds | Holds | Nothing local. Separate accounts, if the service permits. |

Two corrections to the premise:

- **Changing %APPDATA% usually doesn't move the data directory.** Most apps resolve it with `SHGetKnownFolderPath(FOLDERID_RoamingAppData)`. That reads the profile's User Shell Folders registry key, not the environment variable. A different %APPDATA% only works if the app reads the variable directly. A different user profile is reliable.
- **`LogonUser` + `CreateProcessAsUser` does not create a session.** The child runs in the token's TokenSessionId, which is the caller's session unless you hold SeTcbPrivilege and target an existing session. So "runas another user" means **same session, same desktop**. FindWindow, pipes and ports remain shared.
  - A `Local\` mutex is in the same namespace too. The default DACL may deny user B, so `CreateMutex` returns ERROR_ACCESS_DENIED instead of ERROR_ALREADY_EXISTS.
  - Some apps treat that as "no other instance" and some as "exit". Test it.

**Windows 10 client licensing.** Windows 10 Pro/Enterprise allows one concurrent interactive session; a second RDP logon disconnects the first. Concurrent sessions require Windows Server with RDS. Patching termsrv.dll to get around this violates the license.

**How to find which guard you have.** Run handle.exe or Process Explorer on the running instance and list Mutant, Event, Section, ALPC Port and File (pipe) handles with names. Use WinObj for `\Sessions\1\BaseNamedObjects`. ProcMon on the second instance shows its file, pipe and registry activity before exit. API Monitor or an ETW OB_HANDLE trace shows OpenMutex/CreateMutex, FindWindow and connect calls.

---

## 2) Channels that can deliver text to an engine-rendered field

"Foreground" means the target must be the focus window of the **active input desktop**, and the injector must also be on that desktop.

| Rank (most likely to work here) | Channel | Needs foreground? | Needs AttachThreadInput? | Notes |
|---|---|---|---|---|
| 1 | SendInput, **scan codes** (`KEYEVENTF_SCANCODE`) | Yes | No | Appears as normal WM_KEYDOWN / WM_CHAR **and** as WM_INPUT (hDevice = NULL). Works with engines that read raw scan codes. The best default for engines. |
| 2 | SendInput `KEYEVENTF_UNICODE` | Yes | No | Arrives as VK_PACKET, then WM_CHAR via TranslateMessage. Engines that read key state, scan codes or Raw Input see nothing useful. Blocked by UIPI toward higher integrity. |
| 3 | PostMessage WM_CHAR (+ WM_KEYDOWN/UP) to the render HWND | **No** | No (only to fake GetKeyState via SetKeyboardState) | Works if the engine takes text from WM_CHAR in its wndproc; many do. Doesn't update async key state. Many engines drop input while they believe they're unfocused, so you may need to post WM_ACTIVATE/WM_SETFOCUS first. Same session only; HWND tables are per-session. |
| 4 | Virtual HID keyboard (VHF/KMDF driver, filter driver) | Yes | No | Indistinguishable from hardware: real hDevice, no INJECTED flag. Physical-path input only reaches the **console-connected** session. Needs a signed driver or test signing. |
| 5 | IME / TSF composition | Yes (IME is bound to the focused thread) | No, but you can't drive another process's HIMC from outside | The only real route is a custom TSF text service, which loads a DLL into the target. Works only if the engine handles WM_IME_* or TSF. Heavy. |
| 6 | Raw Input registration | n/a | n/a | **Not a delivery channel.** It's how the *target* reads input. You can't forge WM_INPUT, because GetRawInputData rejects fabricated handles. Its data comes from #1, #2 or #4. Receiving in the background needs RIDEV_INPUTSINK on the *target's* side. |
| 7 | UI Automation | n/a | n/a | TextPattern is read-only; writes go through ValuePattern.SetValue. You have 0 UIA descendants, so it's **unavailable**. This is also why the Windows touch keyboard never auto-appears. |
| 8 | Injector in another session | — | — | **Impossible.** SendInput only affects the caller's own session and input desktop. Run an agent *inside* each target session. In a disconnected or locked session there is no active input desktop: SendInput fails and D3D presentation may stall. |

On the missing on-screen keyboard: in pad mode the app probably expects its *own* virtual keyboard, or a platform text-entry API (for example a store overlay's gamepad text input). It does not expect keystrokes.

---

## 3) Topologies for N individually foreground-able instances

| Topology | Resource cost | Likelihood the guard is still shared | Foreground / input reality |
|---|---|---|---|
| **N install copies under different users, same session** | Lowest (N × app) | **Highest.** Local\ and Global\ objects, FindWindow, pipes, ports and services are all shared. Only path- or SID-keyed guards break. | One foreground window for the whole set. You must serialize focus changes, and SetForegroundWindow is subject to foreground lock. Use PostMessage if the app tolerates it. |
| **N Windows user sessions** | Medium (per-session csrss, winlogon, dwm ≈ 100–300 MB, plus the app). On Windows 10 client: **not possible without a Server SKU.** | Medium. Breaks Local\, FindWindow and COM. Still shared: Global\, pipes, ALPC, TCP ports, ProgramData files, launcher services, kernel drivers. | Each session has its own foreground, but each must stay **connected** to render and accept input. Input needs an agent inside each session. |
| **N VMs** | Highest (full OS each). The D3D app needs GPU partitioning or passthrough, otherwise it runs on a basic or WARP adapter. | **Lowest.** Only server-side or account checks remain (plus hardware fingerprinting, if any). | Each VM has its own console and foreground. Drive it with an in-guest agent. Cleanest isolation. |

Ranking:
- **By cost:** copies < sessions < VMs.
- **By guard leakage:** copies > sessions > VMs.
- **On Windows 10 client,** sessions effectively drop out, so it's a choice between copies (if the guard is path- or user-keyed) and VMs.
- **Sandboxing tools** that virtualize the object namespace sit between copies and VMs, but anti-cheat and DRM often refuse them.

If this is a client for an online service, check its terms first. Multi-instance use, handle-closing or namespace tricks may be prohibited or flagged by anti-cheat.

---

## 4) Raw Input vs. XInput mode switch

**Raw Input hypothesis.** Cheapest measurement: a message log (Spy++ or a WH_GETMESSAGE hook) on the render HWND while you inject one scan-code key and one Unicode key.
- If you see **WM_INPUT but no WM_KEYDOWN/WM_CHAR**, the app registered with RIDEV_NOLEGACY and reads Raw Input.
- In that case scan-code injection should work and VK_PACKET won't.
- If scan codes also fail while WM_INPUT arrives, the app is filtering injected input (hDevice == NULL).

**XInput mode hypothesis.** Cheapest measurement: **keep the pad device present but idle**, press a key, and watch the UI. Engines with a "last-used device" mode swap their button prompts and layout back to keyboard and mouse. Then send one pad report and see whether it flips again.

Corroborate that the process actually holds or opens the XUSB device interface:
- In ProcMon, filter CreateFile paths containing `ec87f1e3-c13b-4100-b5f7-8b84d54260cb`.
- Or check whether `xinput1_4.dll` or Windows.Gaming.Input is loaded and opened during frames.

Your existing data (typing works once the pad is gone) already favors the XInput mode switch.

---

## Discriminating observations, external recording only

| Candidate cause | Discriminating observation |
|---|---|
| **A. Session-local named object guard** (mutex/event) | handle.exe shows a named Mutant/Event under `\Sessions\1\BaseNamedObjects`. The second instance opens it, then exits or signals. |
| **B. Machine-wide IPC guard** (pipe, ALPC or port) | ProcMon shows the second instance CreateFile-ing `\\.\pipe\…`, or netstat/ETW TCP shows a loopback connect. The old pid exits right after. |
| **C. FindWindow guard** | A WH_CBT/SHELL hook or Spy++ shows the old window getting WM_COPYDATA or SetForegroundWindow from the new pid. There's no named-object traffic before it. |
| **D. Per-user file guard** | ProcMon shows an exclusive open or lock on a file under the user profile, with SHARING VIOLATION or ALREADY EXISTS, before exit. |
| **E. Launcher / takeover guard** | The new pid's parent is a launcher or service, not your shell. The old pid's exit is preceded by IPC from the launcher. |
| **F. XInput mode gating** | With the pad present but idle, one real or injected key press swaps the UI prompts. WM_KEYDOWN/WM_CHAR *are* delivered to the HWND (message log) yet no text appears. Handle or ProcMon trace shows the XUSB interface in use. |
| **G. Raw Input reading / injected-input filtering** | The message log shows WM_INPUT and no legacy key messages (NOLEGACY), or both arrive but only hardware (hDevice ≠ 0) produces text. The pad being present makes no difference. |
| **H. Focus not actually on the render window** | GetForegroundWindow or GetGUIThreadInfo (hwndFocus) from outside is not the render HWND; the engine draws its caret regardless. Injected keys reach another window, visible in an LL keyboard hook plus the foreground pid. |
| **I. Mouse coordinate scaling** (DPI or swap-chain stretch) | The hit error grows linearly with distance from the client origin. The ratio matches the DPI scale or swap-chain/client size. An LL mouse hook shows the injected point differs from the intended one, or lands on the right physical point while the engine maps it elsewhere. |
| **J. Stale layout or frame timing** | The error is a constant offset after re-layout, or vanishes when you re-capture after the re-render. In the LL hook, down and up arrive less than 1 frame apart. Adding hover plus 2-frame gaps fixes the "never takes focus" field. |