$log = 'C:\px-signup\f2.txt'
"start " + (Get-Date -Format 'HH:mm:ss') | Out-File $log -Encoding ascii
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W9 {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
}
"@
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
$app = $p.MainWindowHandle
[W9]::ShowWindow($app, 9) | Out-Null
$fg = [W9]::GetForegroundWindow()
$fgPid = 0
$fgTid = [W9]::GetWindowThreadProcessId($fg, [ref]$fgPid)
$myTid = [W9]::GetCurrentThreadId()
[W9]::AttachThreadInput($myTid, $fgTid, $true) | Out-Null
[W9]::BringWindowToTop($app) | Out-Null
[W9]::SetForegroundWindow($app) | Out-Null
Start-Sleep -Milliseconds 400
[W9]::AttachThreadInput($myTid, $fgTid, $false) | Out-Null
Start-Sleep -Milliseconds 500
$fg2 = [W9]::GetForegroundWindow()
$fg2Pid = 0
[W9]::GetWindowThreadProcessId($fg2, [ref]$fg2Pid) | Out-Null
"app_pid=" + $p.Id + " foreground_pid=" + $fg2Pid + " ok=" + ($fg2Pid -eq $p.Id) | Out-File $log -Append -Encoding ascii
function Tap($x, $y) {
    [W9]::SetCursorPos($x, $y) | Out-Null
    Start-Sleep -Milliseconds 250
    [W9]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 90
    [W9]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 450
}
function Shot($path) {
    $b = New-Object Drawing.Bitmap 826, 700
    $g = [Drawing.Graphics]::FromImage($b)
    $g.CopyFromScreen(234, 200, 0, 0, $b.Size)
    $b.Save($path)
    $g.Dispose(); $b.Dispose()
}
Tap 642 455
[System.Windows.Forms.SendKeys]::SendWait('01152005')
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\g_dob.png'
Tap 642 527
[System.Windows.Forms.SendKeys]::SendWait('RvnKade2711')
Start-Sleep -Milliseconds 600
Tap 642 600
[System.Windows.Forms.SendKeys]::SendWait('Tz9Kq2mW')
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\g_filled.png'
"done" | Out-File $log -Append -Encoding ascii
