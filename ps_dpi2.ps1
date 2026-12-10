$out = 'C:\px-signup\dpi2.txt'
$lines = @()
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class DP2 {
  [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr ctx);
  [DllImport("shcore.dll")] public static extern int SetProcessDpiAwareness(int v);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern int GetSystemMetrics(int idx);
  [DllImport("user32.dll")] public static extern IntPtr GetDC(IntPtr h);
  [DllImport("gdi32.dll")] public static extern int GetDeviceCaps(IntPtr dc, int idx);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
}
"@
$lines += "before=" + [DP2]::GetSystemMetrics(0) + "x" + [DP2]::GetSystemMetrics(1)
$ok1 = [DP2]::SetProcessDpiAwarenessContext([IntPtr](-4))
$lines += "pmv2=" + $ok1
$lines += "after_pmv2=" + [DP2]::GetSystemMetrics(0) + "x" + [DP2]::GetSystemMetrics(1)
if (-not $ok1) {
    $r = [DP2]::SetProcessDpiAwareness(2)
    $lines += "shcore2=" + $r
    $lines += "after_shcore=" + [DP2]::GetSystemMetrics(0) + "x" + [DP2]::GetSystemMetrics(1)
}
$p = New-Object DP2+POINT
[DP2]::SetCursorPos(960, 466) | Out-Null
Start-Sleep -Milliseconds 200
[DP2]::GetCursorPos([ref]$p) | Out-Null
$lines += "cursor_after_set=" + $p.X + "," + $p.Y
$lines | Out-File $out -Encoding ascii
