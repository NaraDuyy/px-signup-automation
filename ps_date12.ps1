$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WX {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  public struct POINT { public int X, Y; }
}
"@
function Focus-App {
  $p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
  $app = $p.MainWindowHandle
  $fg = [WX]::GetForegroundWindow()
  $fpid = 0
  $ftid = [WX]::GetWindowThreadProcessId($fg, [ref]$fpid)
  $mtid = [WX]::GetCurrentThreadId()
  [WX]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
  [WX]::BringWindowToTop($app) | Out-Null
  [WX]::SetForegroundWindow($app) | Out-Null
  Start-Sleep -Milliseconds 250
  [WX]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  Start-Sleep -Milliseconds 400
  return $app
}
function Tap([int]$x, [int]$y) {
  [WX]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 500
  [WX]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 90
  [WX]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 700
}
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path)
  $g.Dispose(); $b.Dispose()
}
Focus-App | Out-Null
Tap 960 216
Start-Sleep -Seconds 3
Shot 'C:\px-signup\p_date.png'
"date_clicked" | Out-File 'C:\px-signup\d12.txt' -Encoding ascii
