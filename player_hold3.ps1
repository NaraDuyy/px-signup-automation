$log = 'C:\px-signup\p3.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WT {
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
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
$app = $p.MainWindowHandle
$fg = [WT]::GetForegroundWindow()
$fpid = 0
$ftid = [WT]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WT]::GetCurrentThreadId()
[WT]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WT]::BringWindowToTop($app) | Out-Null
[WT]::SetForegroundWindow($app) | Out-Null
Start-Sleep -Milliseconds 300
[WT]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 600
# hover to wake hit-testing, then a long press
[WT]::SetCursorPos(960, 484) | Out-Null
Start-Sleep -Milliseconds 700
[WT]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 380
[WT]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Seconds 8
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\p_form3.png')
$g.Dispose(); $b.Dispose()
$fg2 = [WT]::GetForegroundWindow()
"fgapp=" + ($fg2 -eq $app) + " hold_done" | Out-File $log -Encoding ascii
