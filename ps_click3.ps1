$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WI {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  public struct RECT { public int L, T, R, B; }
}
"@
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path)
  $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\c3.txt'
$lines = @()
$script:hwnd = [IntPtr]::Zero
$cb = [WI+EnumProc]{
    param($h, $l)
    if (-not [WI]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WI]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[WI]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
$rc = New-Object WI+RECT
[WI]::GetWindowRect($h, [ref]$rc) | Out-Null
$lines += "hwnd=" + $h + " rect=" + $rc.L + "," + $rc.T + "," + $rc.R + "," + $rc.B
[WI]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
$fg = [WI]::GetForegroundWindow()
$fpid = 0
$ftid = [WI]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WI]::GetCurrentThreadId()
[WI]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WI]::BringWindowToTop($h) | Out-Null
[WI]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 250
[WI]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 600
$lines += "fg_ok=" + ([WI]::GetForegroundWindow() -eq $h)
Shot 'C:\px-signup\p_c3a.png'
[WI]::SetCursorPos(486, 428) | Out-Null
Start-Sleep -Milliseconds 500
[WI]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 360
[WI]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Seconds 4
Shot 'C:\px-signup\p_c3b.png'
$lines += "clicked"
$lines | Out-File $out -Encoding ascii
