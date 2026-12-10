$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WC {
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
function Focus-App {
  $p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
  $app = $p.MainWindowHandle
  $fg = [WC]::GetForegroundWindow()
  $fpid = 0
  $ftid = [WC]::GetWindowThreadProcessId($fg, [ref]$fpid)
  $mtid = [WC]::GetCurrentThreadId()
  [WC]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
  [WC]::BringWindowToTop($app) | Out-Null
  [WC]::SetForegroundWindow($app) | Out-Null
  Start-Sleep -Milliseconds 250
  [WC]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  Start-Sleep -Milliseconds 400
}
function Hold([int]$x, [int]$y, [int]$ms) {
  [WC]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 450
  [WC]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds $ms
  [WC]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
Focus-App
# open the signup form: maximized Create Account sits at (960,484)
Hold 960 484 380
Start-Sleep -Seconds 3
Shot 'C:\px-signup\p_f1.png'
# the calendar icon on the right edge of the Birthday field
Focus-App
Hold 1184 216 400
Start-Sleep -Seconds 2
Shot 'C:\px-signup\p_cal.png'
"cal_done" | Out-File 'C:\px-signup\cal.txt' -Encoding ascii
