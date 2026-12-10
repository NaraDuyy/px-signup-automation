$log = 'C:\px-signup\u2.txt'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WO {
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
[WO]::ShowWindow($app, 9) | Out-Null
$fg = [WO]::GetForegroundWindow()
$fgPid = 0
$fgTid = [WO]::GetWindowThreadProcessId($fg, [ref]$fgPid)
$myTid = [WO]::GetCurrentThreadId()
[WO]::AttachThreadInput($myTid, $fgTid, $true) | Out-Null
[WO]::BringWindowToTop($app) | Out-Null
[WO]::SetForegroundWindow($app) | Out-Null
Start-Sleep -Milliseconds 300
[WO]::AttachThreadInput($myTid, $fgTid, $false) | Out-Null
Start-Sleep -Milliseconds 700
function Tap($x, $y) {
    [WO]::SetCursorPos($x, $y) | Out-Null
    Start-Sleep -Milliseconds 250
    [WO]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 80
    [WO]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 350
}
function Shot($path) {
    $b = New-Object Drawing.Bitmap 1000, 800
    $g = [Drawing.Graphics]::FromImage($b)
    $g.CopyFromScreen(200, 180, 0, 0, $b.Size)
    $b.Save($path)
    $g.Dispose(); $b.Dispose()
}
Tap 642 467
Tap 642 467
Start-Sleep -Milliseconds 700
"fg_ok=" + ([WO]::GetForegroundWindow() -eq $app) | Out-File $log -Encoding ascii
foreach ($ch in 'RvnKade2711'.ToCharArray()) {
    [System.Windows.Forms.SendKeys]::SendWait($ch)
    Start-Sleep -Milliseconds 70
}
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\u_user.png'
"typed" | Out-File $log -Append -Encoding ascii
