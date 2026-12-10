$ErrorActionPreference = 'SilentlyContinue'
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WCh {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr parent, EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  public struct RECT { public int L, T, R, B; }
}
"@
$out = 'C:\px-signup\child.txt'
$lines = @()
$script:top = [IntPtr]::Zero
$cbTop = [WCh+EnumProc]{
    param($h, $l)
    if (-not [WCh]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WCh]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:top = $h; return $false }
    return $true
}
[WCh]::EnumWindows($cbTop, [IntPtr]::Zero) | Out-Null
$h = $script:top
$wpid = 0
[WCh]::GetWindowThreadProcessId($h, [ref]$wpid) | Out-Null
$lines += "top=" + $h + " pid=" + $wpid
$kids = @()
$cb = [WCh+EnumProc]{
    param($k, $l)
    $cls = New-Object System.Text.StringBuilder 256
    [WCh]::GetClassName($k, $cls, 256) | Out-Null
    $txt = New-Object System.Text.StringBuilder 256
    [WCh]::GetWindowText($k, $txt, 256) | Out-Null
    $kp = 0
    [WCh]::GetWindowThreadProcessId($k, [ref]$kp) | Out-Null
    $r = New-Object WCh+RECT
    [WCh]::GetWindowRect($k, [ref]$r) | Out-Null
    $vis = [WCh]::IsWindowVisible($k)
    $script:kids += ("  hwnd=" + $k + " pid=" + $kp + " vis=" + $vis + " class=" + $cls.ToString() + " rect=" + $r.L + "," + $r.T + "," + $r.R + "," + $r.B + " text='" + $txt.ToString() + "'")
    return $true
}
[WCh]::EnumChildWindows($h, $cb, [IntPtr]::Zero) | Out-Null
$lines += "children=" + @($kids).Count
$lines += $kids
$lines | Out-File $out -Encoding utf8
