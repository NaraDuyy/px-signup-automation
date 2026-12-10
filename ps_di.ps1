$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class DI {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RR r);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern IntPtr GetProcessWindowStation();
  [DllImport("user32.dll")] public static extern IntPtr GetThreadDesktop(uint tid);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [StructLayout(LayoutKind.Sequential)] public struct RR { public int L, T, R, B; }
}
"@
$out = 'C:\px-signup\di.txt'
$lines = @()
$lines += "this_pid=$PID session=" + [System.Diagnostics.Process]::GetCurrentProcess().SessionId
$lines += "winsta=" + [DI]::GetProcessWindowStation() + " desktop=" + [DI]::GetThreadDesktop([DI]::GetCurrentThreadId())
$lines += "fg=" + [DI]::GetForegroundWindow()
$cb = [DI+EnumProc]{
    param($h, $l)
    if (-not [DI]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [DI]::GetClassName($h, $sb, 256) | Out-Null
    $t = New-Object System.Text.StringBuilder 256
    [DI]::GetWindowText($h, $t, 256) | Out-Null
    $p = 0
    [DI]::GetWindowThreadProcessId($h, [ref]$p) | Out-Null
    $r = New-Object DI+RR
    [DI]::GetWindowRect($h, [ref]$r) | Out-Null
    $script:lines += ("hwnd=" + $h + " pid=" + $p + " cls=" + $sb.ToString() + " rect=" + $r.L + "," + $r.T + "," + $r.R + "," + $r.B + " title=" + $t.ToString())
    return $true
}
[DI]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$lines += '--- roblox procs ---'
$lines += (Get-CimInstance Win32_Process -Filter "Name='RobloxPlayerBeta.exe'" | ForEach-Object { "pid=" + $_.ProcessId + " session=" + $_.SessionId + " created=" + $_.CreationDate + " cmd=" + $_.CommandLine })
$lines += '--- sessions ---'
$lines += (query session 2>&1)
$lines | Out-File $out -Encoding ascii
