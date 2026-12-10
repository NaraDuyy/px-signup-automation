$log = 'C:\px-signup\e2.txt'
"start " + (Get-Date -Format 'HH:mm:ss') | Out-File $log -Encoding ascii
Get-Process powershell_ise -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W3 {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  public struct RECT { public int Left, Top, Right, Bottom; }
}
"@
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
"hwnd=" + $p.MainWindowHandle + " title=[" + $p.MainWindowTitle + "]" | Out-File $log -Append -Encoding ascii
[W3]::ShowWindow($p.MainWindowHandle, 9) | Out-Null
Start-Sleep -Milliseconds 600
[W3]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 900
$fg = [W3]::GetForegroundWindow()
$fgpid = 0
[W3]::GetWindowThreadProcessId($fg, [ref]$fgpid) | Out-Null
"foreground_pid=" + $fgpid | Out-File $log -Append -Encoding ascii
$r = New-Object W3+RECT
[W3]::GetWindowRect($p.MainWindowHandle, [ref]$r) | Out-Null
"rect=" + $r.Left + "," + $r.Top + "," + $r.Right + "," + $r.Bottom | Out-File $log -Append -Encoding ascii
$cx = [int](($r.Right - $r.Left) / 2)
$cy = 464 - $r.Top
"click_at=" + ($r.Left + $cx) + "," + ($r.Top + $cy) | Out-File $log -Append -Encoding ascii
[W3]::SetCursorPos($r.Left + $cx, $r.Top + $cy) | Out-Null
Start-Sleep -Milliseconds 400
[W3]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 90
[W3]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Seconds 9
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\e2.png')
$g.Dispose(); $b.Dispose()
"shot=ok" | Out-File $log -Append -Encoding ascii
