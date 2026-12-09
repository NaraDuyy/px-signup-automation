$log = 'C:\px-signup\p2.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WS {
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
$fg = [WS]::GetForegroundWindow()
$fpid = 0
$ftid = [WS]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WS]::GetCurrentThreadId()
[WS]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WS]::BringWindowToTop($app) | Out-Null
[WS]::SetForegroundWindow($app) | Out-Null
Start-Sleep -Milliseconds 300
[WS]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 600
[WS]::SetCursorPos(960, 484) | Out-Null
Start-Sleep -Milliseconds 300
[WS]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 90
[WS]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Seconds 7
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\p_form2.png')
$g.Dispose(); $b.Dispose()
"clicked 960,484" | Out-File $log -Encoding ascii
