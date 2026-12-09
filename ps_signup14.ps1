$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WZ {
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
  $fg = [WZ]::GetForegroundWindow()
  $fpid = 0
  $ftid = [WZ]::GetWindowThreadProcessId($fg, [ref]$fpid)
  $mtid = [WZ]::GetCurrentThreadId()
  [WZ]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
  [WZ]::BringWindowToTop($app) | Out-Null
  [WZ]::SetForegroundWindow($app) | Out-Null
  Start-Sleep -Milliseconds 250
  [WZ]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  Start-Sleep -Milliseconds 400
  return $app
}
function Hold([int]$x, [int]$y, [int]$ms) {
  [WZ]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 350
  [WZ]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds $ms
  [WZ]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
}
function DragDown([int]$x, [int]$y1, [int]$y2) {
  [WZ]::SetCursorPos($x, $y1) | Out-Null
  Start-Sleep -Milliseconds 120
  [WZ]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 120
  $steps = 8
  for ($i = 1; $i -le $steps; $i++) {
    $y = $y1 + [int](($y2 - $y1) * $i / $steps)
    [WZ]::SetCursorPos($x, $y) | Out-Null
    Start-Sleep -Milliseconds 18
  }
  Start-Sleep -Milliseconds 120
  [WZ]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 260
}
$log = 'C:\px-signup\signup14.txt'
$lines = @()
Focus-App | Out-Null
# year 2021 -> 2005 : one year per long drag
for ($i = 0; $i -lt 16; $i++) { DragDown 1224 532 652 }
Focus-App | Out-Null
Shot 'C:\px-signup\p_year14.png'
Hold 960 602 250
Start-Sleep -Seconds 2
Shot 'C:\px-signup\p_confirm14.png'
$lines += "dob_confirmed"
# username
Focus-App | Out-Null
$user = 'DuyAnh' + (Get-Random -Minimum 100000 -Maximum 999999)
$pass = 'Mk' + (Get-Random -Minimum 100000 -Maximum 999999) + '!aA1'
$lines += "user=" + $user
Hold 960 284 120
Start-Sleep -Milliseconds 400
[System.Windows.Forms.SendKeys]::SendWait($user)
Start-Sleep -Milliseconds 600
Shot 'C:\px-signup\p_user14.png'
Hold 960 364 120
Start-Sleep -Milliseconds 400
[System.Windows.Forms.SendKeys]::SendWait($pass)
Start-Sleep -Milliseconds 600
Shot 'C:\px-signup\p_pass14.png'
# submit
Focus-App | Out-Null
Hold 960 544 380
Start-Sleep -Seconds 12
Shot 'C:\px-signup\p_submit14.png'
$f = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\logs') -Filter *.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$tail = Get-Content $f.FullName -Tail 200
$lines += "--- recent http/signup lines ---"
$lines += ($tail | Select-String -Pattern 'signup|SignUp|status:4|status:5|challenge|captcha|HttpError' | Select-Object -Last 15 | ForEach-Object { $x = $_.Line.Trim(); if ($x.Length -gt 160) { $x = $x.Substring(0,160) }; $x })
$lines | Out-File $log -Encoding ascii
