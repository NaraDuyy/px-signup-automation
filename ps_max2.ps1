$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WX2 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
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
$out = 'C:\px-signup\max2.txt'
$lines = @()
$script:hwnd = [IntPtr]::Zero
$cb = [WX2+EnumProc]{
    param($h, $l)
    if (-not [WX2]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WX2]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[WX2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
[WX2]::ShowWindow($h, 3) | Out-Null
Start-Sleep -Milliseconds 700
[WX2]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
$fg = [WX2]::GetForegroundWindow()
$fpid = 0
$ftid = [WX2]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WX2]::GetCurrentThreadId()
[WX2]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WX2]::BringWindowToTop($h) | Out-Null
[WX2]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 250
[WX2]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 900
$rc = New-Object WX2+RECT
[WX2]::GetWindowRect($h, [ref]$rc) | Out-Null
$lines += "hwnd=" + $h + " rect=" + $rc.L + "," + $rc.T + "," + $rc.R + "," + $rc.B
$lines += "fg_ok=" + ([WX2]::GetForegroundWindow() -eq $h)
Shot 'C:\px-signup\p_m0.png'
# hover first so the engine registers the pointer over the control, then press
[WX2]::SetCursorPos(700, 464) | Out-Null
Start-Sleep -Milliseconds 300
[WX2]::SetCursorPos(960, 464) | Out-Null
Start-Sleep -Milliseconds 700
Shot 'C:\px-signup\p_m1.png'
[WX2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 380
[WX2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Seconds 4
Shot 'C:\px-signup\p_m2.png'
$lines += "done"
$lines | Out-File $out -Encoding ascii
