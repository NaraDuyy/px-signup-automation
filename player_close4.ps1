$log = 'C:\px-signup\p4.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WU {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
}
"@
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path)
  $g.Dispose(); $b.Dispose()
}
function Tap([int]$x, [int]$y) {
  [WU]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 600
  [WU]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 350
  [WU]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
$app = $p.MainWindowHandle
$fg = [WU]::GetForegroundWindow()
$fpid = 0
$ftid = [WU]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WU]::GetCurrentThreadId()
[WU]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WU]::BringWindowToTop($app) | Out-Null
[WU]::SetForegroundWindow($app) | Out-Null
Start-Sleep -Milliseconds 300
[WU]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 600
# close the sign-in panel with the little X at top-left of the overlay
Tap 20 90
Start-Sleep -Seconds 3
Shot 'C:\px-signup\p_land.png'
Start-Sleep -Milliseconds 400
# now hit the upper (Create Account) button
Tap 960 484
Start-Sleep -Seconds 7
Shot 'C:\px-signup\p_after484.png'
"done" | Out-File $log -Encoding ascii
