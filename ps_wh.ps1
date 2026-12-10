$ErrorActionPreference = 'SilentlyContinue'
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WH {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetProcessWindowStation();
  [DllImport("user32.dll")] public static extern bool GetUserObjectInformation(IntPtr h, int idx, StringBuilder buf, int len, out int need);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [DllImport("user32.dll")] public static extern IntPtr GetThreadDesktop(uint tid);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R rr);
  [StructLayout(LayoutKind.Sequential)] public struct R { public int L, T, Rr, B; }
}
"@
$out = 'C:\px-signup\wh.txt'
$lines = @()
$fg = [WH]::GetForegroundWindow()
$p = 0
[WH]::GetWindowThreadProcessId($fg, [ref]$p) | Out-Null
$cls = New-Object System.Text.StringBuilder 256
[WH]::GetClassName($fg, $cls, 256) | Out-Null
$ttl = New-Object System.Text.StringBuilder 256
[WH]::GetWindowText($fg, $ttl, 256) | Out-Null
$pn = ''
try { $pn = (Get-Process -Id $p -ErrorAction Stop).ProcessName } catch {}
$lines += ("fg=" + $fg + " pid=" + $p + " proc=" + $pn + " cls=" + $cls.ToString() + " title=" + $ttl.ToString())
$sb2 = New-Object System.Text.StringBuilder 256
$need = 0
[WH]::GetUserObjectInformation([WH]::GetProcessWindowStation(), 2, $sb2, 256, [ref]$need) | Out-Null
$lines += "winsta=" + $sb2.ToString()
$sb3 = New-Object System.Text.StringBuilder 256
[WH]::GetUserObjectInformation([WH]::GetThreadDesktop([WH]::GetCurrentThreadId()), 2, $sb3, 256, [ref]$need) | Out-Null
$lines += "desktop=" + $sb3.ToString()
$lines += '--- all windows of roblox procs ---'
$pids = @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | ForEach-Object { $_.Id })
$lines += "roblox_pids=" + ($pids -join ',')
$cb = [WH+EnumProc]{
    param($w, $l)
    $pp = 0
    [WH]::GetWindowThreadProcessId($w, [ref]$pp) | Out-Null
    if ($script:pids -contains $pp) {
        $c = New-Object System.Text.StringBuilder 256
        [WH]::GetClassName($w, $c, 256) | Out-Null
        $t = New-Object System.Text.StringBuilder 256
        [WH]::GetWindowText($w, $t, 256) | Out-Null
        $r = New-Object WH+R
        [WH]::GetWindowRect($w, [ref]$r) | Out-Null
        $script:lines += ("  hwnd=" + $w + " cls=" + $c.ToString() + " visible=" + [WH]::IsWindowVisible($w) + " rect=" + $r.L + "," + $r.T + "," + $r.Rr + "," + $r.B + " title=" + $t.ToString())
    }
    return $true
}
$lines | Out-File $out -Encoding ascii
[WH]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$lines | Out-File $out -Encoding ascii
