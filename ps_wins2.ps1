$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\wins2.txt'
$lines = @()
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WI {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr h, uint cmd);
}
"@
$cb = [WI+EnumProc]{
    param($h, $l)
    if (-not [WI]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WI]::GetClassName($h, $sb, 256) | Out-Null
    $t = New-Object System.Text.StringBuilder 256
    [WI]::GetWindowText($h, $t, 256) | Out-Null
    $pid2 = 0
    [WI]::GetWindowThreadProcessId($h, [ref]$pid2) | Out-Null
    $r = New-Object WI+RECT
    [WI]::GetWindowRect($h, [ref]$r) | Out-Null
    $pn = ''
    try { $pn = (Get-Process -Id $pid2 -ErrorAction Stop).ProcessName } catch { $pn = '?' }
    $script:lines += ("pid=" + $pid2 + " proc=" + $pn + " cls=" + $sb.ToString() + " rect=" + $r.L + "," + $r.T + "," + $r.R + "," + $r.B + " title=" + $t.ToString())
    return $true
}
[WI]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$lines += '--- processes ---'
$lines += (Get-Process | Where-Object { $_.MainWindowTitle -ne '' -or $_.ProcessName -match 'roblox|python|webview' } | ForEach-Object { $_.ProcessName + ":" + $_.Id + " win=" + $_.MainWindowTitle })
$lines | Out-File $out -Encoding ascii
