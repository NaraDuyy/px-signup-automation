$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WD {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, ref RECT r);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  public struct RECT { public int L, T, R, B; }
}
"@
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path)
  $g.Dispose(); $b.Dispose()
}
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
$app = $p.MainWindowHandle
$rc = New-Object WD+RECT
[WD]::GetWindowRect($app, [ref]$rc) | Out-Null
$fg = [WD]::GetForegroundWindow()
$fpid = 0
$ftid = [WD]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WD]::GetCurrentThreadId()
[WD]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WD]::BringWindowToTop($app) | Out-Null
[WD]::SetForegroundWindow($app) | Out-Null
Start-Sleep -Milliseconds 250
[WD]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 500
Shot 'C:\px-signup\p_now.png'
[WD]::SetCursorPos(960, 464) | Out-Null
Start-Sleep -Milliseconds 600
[WD]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 380
[WD]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Seconds 4
Shot 'C:\px-signup\p_f2.png'
("rect=" + $rc.L + "," + $rc.T + "," + $rc.R + "," + $rc.B) | Out-File 'C:\px-signup\f2.txt' -Encoding ascii
