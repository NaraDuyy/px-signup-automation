$log = 'C:\px-signup\sub.txt'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WN {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
}
"@
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
$app = $p.MainWindowHandle
[WN]::ShowWindow($app, 9) | Out-Null
$fg = [WN]::GetForegroundWindow()
$fgPid = 0
$fgTid = [WN]::GetWindowThreadProcessId($fg, [ref]$fgPid)
$myTid = [WN]::GetCurrentThreadId()
[WN]::AttachThreadInput($myTid, $fgTid, $true) | Out-Null
[WN]::BringWindowToTop($app) | Out-Null
[WN]::SetForegroundWindow($app) | Out-Null
Start-Sleep -Milliseconds 300
[WN]::AttachThreadInput($myTid, $fgTid, $false) | Out-Null
Start-Sleep -Milliseconds 600
function Tap($x, $y) {
    [WN]::SetCursorPos($x, $y) | Out-Null
    Start-Sleep -Milliseconds 220
    [WN]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 90
    [WN]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 420
}
function Shot($path) {
    $b = New-Object Drawing.Bitmap 1000, 800
    $g = [Drawing.Graphics]::FromImage($b)
    $g.CopyFromScreen(200, 180, 0, 0, $b.Size)
    $b.Save($path)
    $g.Dispose(); $b.Dispose()
}
Tap 642 467
[System.Windows.Forms.SendKeys]::SendWait('RvnKade2711')
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\s_user.png'
"user_typed" | Out-File $log -Encoding ascii
Tap 642 743
"submitted" | Out-File $log -Append -Encoding ascii
Start-Sleep -Seconds 14
Shot 'C:\px-signup\s_after.png'
$newest = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\logs') -Filter '*_last.log' -ErrorAction SilentlyContinue |
          Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($newest) {
    "log=" + $newest.Name | Out-File $log -Append -Encoding ascii
    Get-Content $newest.FullName -Tail 120 | Out-File 'C:\px-signup\sub_log.txt' -Encoding ascii
}
"done" | Out-File $log -Append -Encoding ascii
