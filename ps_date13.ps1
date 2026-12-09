$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WY {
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
  $fg = [WY]::GetForegroundWindow()
  $fpid = 0
  $ftid = [WY]::GetWindowThreadProcessId($fg, [ref]$fpid)
  $mtid = [WY]::GetCurrentThreadId()
  [WY]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
  [WY]::BringWindowToTop($app) | Out-Null
  [WY]::SetForegroundWindow($app) | Out-Null
  Start-Sleep -Milliseconds 250
  [WY]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  Start-Sleep -Milliseconds 400
}
function Hold([int]$x, [int]$y, [int]$ms) {
  [WY]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 600
  [WY]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds $ms
  [WY]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
}
Focus-App
Hold 960 216 450
Start-Sleep -Milliseconds 1200
Shot 'C:\px-signup\p_d13a.png'
Start-Sleep -Milliseconds 1800
Shot 'C:\px-signup\p_d13b.png'
# try the calendar icon on the right edge of the same field
Focus-App
Hold 1184 216 450
Start-Sleep -Milliseconds 1200
Shot 'C:\px-signup\p_d13c.png'
"done13" | Out-File 'C:\px-signup\d13.txt' -Encoding ascii
