$ErrorActionPreference = 'SilentlyContinue'
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WDg {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsHungAppWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr SendMessageTimeout(IntPtr h, uint msg, IntPtr w, IntPtr l, uint flags, uint timeout, out IntPtr res);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int idx);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr h);
  public struct RECT { public int L, T, R, B; }
}
"@
$out = 'C:\px-signup\diag.txt'
$lines = @()
$script:wh = [IntPtr]::Zero
$cb = [WDg+EnumProc]{
    param($h, $l)
    if (-not [WDg]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WDg]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:wh = $h; return $false }
    return $true
}
[WDg]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:wh
$wpid = 0
[WDg]::GetWindowThreadProcessId($h, [ref]$wpid) | Out-Null
$proc = Get-Process -Id $wpid -ErrorAction SilentlyContinue
$lines += "hwnd=" + $h + " owner_pid=" + $wpid + " name=" + $proc.ProcessName + " session=" + $proc.SessionId
$lines += "hung=" + [WDg]::IsHungAppWindow($h) + " enabled=" + [WDg]::IsWindowEnabled($h)
$lines += "exstyle=0x" + ([WDg]::GetWindowLong($h, -20)).ToString("X8") + " style=0x" + ([WDg]::GetWindowLong($h, -16)).ToString("X8")
$res = [IntPtr]::Zero
$r1 = [WDg]::SendMessageTimeout($h, 0x0000, [IntPtr]::Zero, [IntPtr]::Zero, 2, 3000, [ref]$res)
$lines += "wm_null_ret=" + $r1 + " last_err=" + [System.Runtime.InteropServices.Marshal]::GetLastWin32Error()
$pg = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue
foreach ($x in $pg) {
    $lines += "player_proc pid=" + $x.Id + " session=" + $x.SessionId + " resp=" + $x.Responding + " cpu=" + [math]::Round($x.CPU, 1) + " ws_mb=" + [math]::Round($x.WorkingSet64 / 1MB) + " threads=" + $x.Threads.Count
}
$mine = Get-Process -Id $PID -ErrorAction SilentlyContinue
$lines += "script_proc pid=" + $PID + " session=" + $mine.SessionId + " il=" + [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
$lines += "tasksession_helper=" + (Get-Process -Name explorer -ErrorAction SilentlyContinue | Select-Object -First 1).SessionId
$lines | Out-File $out -Encoding ascii
