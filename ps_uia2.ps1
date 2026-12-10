$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WE {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, ref RECT r);
  public struct RECT { public int L, T, R, B; }
}
"@
$out = 'C:\px-signup\uia2.txt'
$lines = @()
$pids = @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | ForEach-Object { $_.Id })
$lines += "player_pids=" + ($pids -join ',')
$found = @()
$cb = [WE+EnumProc]{
    param($h, $l)
    if (-not [WE]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WE]::GetWindowText($h, $sb, 256) | Out-Null
    $title = $sb.ToString()
    $cb2 = New-Object System.Text.StringBuilder 256
    [WE]::GetClassName($h, $cb2, 256) | Out-Null
    $cls = $cb2.ToString()
    $pid = 0
    [WE]::GetWindowThreadProcessId($h, [ref]$pid) | Out-Null
    $r = New-Object WE+RECT
    [WE]::GetWindowRect($h, [ref]$r) | Out-Null
    $w = $r.R - $r.L
    $hh = $r.B - $r.T
    if (($pids -contains [int]$pid) -or $cls -eq 'WINDOWSCLIENT' -or $title -match 'Roblox') {
        $script:found += [pscustomobject]@{ H = $h; Pid = $pid; Cls = $cls; Title = $title; Rect = "$($r.L),$($r.T) ${w}x${hh}"; Area = $w * $hh }
    }
    return $true
}
[WE]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$lines += "matched_windows=" + @($found).Count
$lines += ($found | ForEach-Object { "  hwnd=" + $_.H + " pid=" + $_.Pid + " class=" + $_.Cls + " rect=" + $_.Rect + " title=" + $_.Title })
$pick = $found | Sort-Object Area -Descending | Select-Object -First 1
if (-not $pick) { $lines += "no window"; $lines | Out-File $out -Encoding utf8; exit }
$lines += "pick_hwnd=" + $pick.H + " pid=" + $pick.Pid
$root = [System.Windows.Automation.AutomationElement]::FromHandle($pick.H)
$lines += "root_name='" + $root.Current.Name + "' class=" + $root.Current.ClassName
$all = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
$lines += "descendants=" + $all.Count
$n = 0
foreach ($e in $all) {
    $nm = $e.Current.Name
    if ([string]::IsNullOrWhiteSpace($nm)) { continue }
    $r = $e.Current.BoundingRectangle
    $lines += ("  [" + $e.Current.ControlType.ProgrammaticName.Replace('ControlType.', '') + "] '" + $nm + "' rect=" + [int]$r.X + "," + [int]$r.Y + "," + [int]$r.Width + "x" + [int]$r.Height)
    $n++
    if ($n -ge 40) { break }
}
$lines | Out-File $out -Encoding utf8
