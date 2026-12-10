Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WM {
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
[WM]::ShowWindow($app, 9) | Out-Null
$fg = [WM]::GetForegroundWindow()
$fgPid = 0
$fgTid = [WM]::GetWindowThreadProcessId($fg, [ref]$fgPid)
$myTid = [WM]::GetCurrentThreadId()
[WM]::AttachThreadInput($myTid, $fgTid, $true) | Out-Null
[WM]::BringWindowToTop($app) | Out-Null
[WM]::SetForegroundWindow($app) | Out-Null
Start-Sleep -Milliseconds 300
[WM]::AttachThreadInput($myTid, $fgTid, $false) | Out-Null
Start-Sleep -Milliseconds 500
$b = New-Object Drawing.Bitmap 1000, 800
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(200, 180, 0, 0, $b.Size)
$b.Save('C:\px-signup\snap.png')
$g.Dispose(); $b.Dispose()
$fg2 = [WM]::GetForegroundWindow()
$fg2Pid = 0
[WM]::GetWindowThreadProcessId($fg2, [ref]$fg2Pid) | Out-Null
"fg_pid=" + $fg2Pid + " app_pid=" + $p.Id
