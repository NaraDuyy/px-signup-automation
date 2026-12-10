$out = 'C:\px-signup\wfp.txt'
$lines = @()
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WF3 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(POINT p);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int idx);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern IntPtr GetCapture();
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
}
"@
function Describe([IntPtr]$h) {
    if ($h -eq [IntPtr]::Zero) { return 'zero' }
    $p = 0
    [WF3]::GetWindowThreadProcessId($h, [ref]$p) | Out-Null
    $sb = New-Object System.Text.StringBuilder 256
    [WF3]::GetClassName($h, $sb, 256) | Out-Null
    $tb = New-Object System.Text.StringBuilder 256
    [WF3]::GetWindowText($h, $tb, 256) | Out-Null
    $nm = (Get-Process -Id $p -ErrorAction SilentlyContinue).ProcessName
    $r = New-Object WF3+RECT
    [WF3]::GetWindowRect($h, [ref]$r) | Out-Null
    $ex = [WF3]::GetWindowLong($h, -20)
    return ("hwnd=" + $h + " pid=" + $p + " proc=" + $nm + " cls=" + $sb.ToString() + " title='" + $tb.ToString() + "' rect=" + $r.L + "," + $r.T + "," + $r.R + "," + $r.B + " exStyle=0x" + $ex.ToString('X8'))
}
[WF3]::SetCursorPos(960, 466) | Out-Null
Start-Sleep -Milliseconds 500
$cp = New-Object WF3+POINT
[WF3]::GetCursorPos([ref]$cp) | Out-Null
$lines += ("cursor=" + $cp.X + "," + $cp.Y)
$lines += ("fg=" + (Describe ([WF3]::GetForegroundWindow())))
$lines += ("capture=" + (Describe ([WF3]::GetCapture())))
$pt = New-Object WF3+POINT
$pt.X = 960; $pt.Y = 466
$lines += ("window_from_point " + (Describe ([WF3]::WindowFromPoint($pt))))
$pt2 = New-Object WF3+POINT
$pt2.X = 960; $pt2.Y = 620
$lines += ("window_from_point_low " + (Describe ([WF3]::WindowFromPoint($pt2))))
$lines += "--- visible top-level windows covering the point ---"
$cb = [WF3+EnumProc]{
    param($h, $l)
    if (-not [WF3]::IsWindowVisible($h)) { return $true }
    $r = New-Object WF3+RECT
    [WF3]::GetWindowRect($h, [ref]$r) | Out-Null
    if ($r.L -le 960 -and $r.R -ge 960 -and $r.T -le 466 -and $r.B -ge 466) {
        $script:lines += ("  " + (Describe $h))
    }
    return $true
}
[WF3]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$lines | Out-File $out -Encoding ascii
