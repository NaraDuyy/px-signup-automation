$log = 'C:\px-signup\p1.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WR {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  public struct RECT { public int Left, Top, Right, Bottom; }
  public struct POINT { public int X, Y; }
}
"@
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 3
$v = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\Versions') -Directory -ErrorAction SilentlyContinue |
     Sort-Object LastWriteTime -Descending | Select-Object -First 1
Start-Process -FilePath (Join-Path $v.FullName 'RobloxPlayerBeta.exe')
Start-Sleep -Seconds 32
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
$app = $p.MainWindowHandle
[WR]::ShowWindow($app, 3) | Out-Null
Start-Sleep -Seconds 2
$fg = [WR]::GetForegroundWindow()
$fpid = 0
$ftid = [WR]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WR]::GetCurrentThreadId()
[WR]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WR]::BringWindowToTop($app) | Out-Null
[WR]::SetForegroundWindow($app) | Out-Null
Start-Sleep -Milliseconds 300
[WR]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 700
$rc = New-Object WR+RECT
[WR]::GetClientRect($app, [ref]$rc) | Out-Null
$pt = New-Object WR+POINT
[WR]::ClientToScreen($app, [ref]$pt) | Out-Null
"client_origin=" + $pt.X + "," + $pt.Y + " size=" + ($rc.Right - $rc.Left) + "x" + ($rc.Bottom - $rc.Top) | Out-File $log -Encoding ascii
$w = $rc.Right - $rc.Left
$h = $rc.Bottom - $rc.Top
$cx = $pt.X + [int]($w * 0.494)
$cy = $pt.Y + [int]($h * 0.532)
"click_at=" + $cx + "," + $cy | Out-File $log -Append -Encoding ascii
[WR]::SetCursorPos($cx, $cy) | Out-Null
Start-Sleep -Milliseconds 300
[WR]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 90
[WR]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Seconds 7
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\p_stage1.png')
$g.Dispose(); $b.Dispose()
"shot" | Out-File $log -Append -Encoding ascii
