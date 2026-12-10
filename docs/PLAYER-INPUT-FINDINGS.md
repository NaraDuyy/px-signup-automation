# Player-client input: what actually lands (2026-12-11, hoang10)

## Two bugs fixed this round
1. `FindWindowByClass('WINDOWSCLIENT')` returns 0 on the current client build, so
   `Activate`, the geometry pin and every click silently no-opped. Windows are now
   resolved by owning process (`ui3.FindWindowByProcess`, largest visible window).
2. `px_fill.ps1` 'open' called `[WCTL]::RestoreSize(40,30,1280,860)` - four args into
   a five-arg overload - so the pin threw and was swallowed by
   `$ErrorActionPreference = 'Continue'`. The window stayed 800x600 at the splash and
   the click missed.

After both fixes: `focus=True`, `pin=rect=40,30,1320,890`, and the Create Account
modal opens on a click at (680,424). Verified by screenshot.

## Keyboard reaches the client, but only Enter does anything
Measured with the modal open and the window foregrounded:

| input | method | result |
|---|---|---|
| Tab | ScanKey (wVk=0 + SCAN) | no focus movement |
| text | TypeScanUni, per-char SendInput | username stays empty |
| Escape | ScanKey | modal stays open |
| Escape | VkKey (real VK, no SCAN) | modal stays open |
| click | ClickVD (SendInput mouse) | form opens, works |
| Enter | VkKey 0x0D, modal open | **modal closes** - Enter maps to the modal's Back, not to a field |
| Down then Enter | VkKey 0x28,0x0D at splash | nothing - no focus ring to move |
| click field, then Enter | click (682,340) + VkKey 0x0D | modal closes; field never entered edit mode |

Mouse injection lands; keyboard injection does not, on either channel. The client is
not "keyboard mode" for automation - it filters injected keystrokes (real hardware
works, which is why it feels keyboard-driven when a human sits at it).

## Consequence
Text entry needs an input path that is not SendInput keyboard:
- ViGEm pad + on-screen keyboard (if selecting a text field with pad A opens one).
  All `045E` devices are currently `Status Unknown` and :9999 is down, so the pad
  must be restored first (`schtasks /run /tn px_vg5`).
- Or a hardware HID (KMBox-class) device.
