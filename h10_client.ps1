param([string]$Out = 'C:\px-signup\client_state.txt', [switch]$Front, [string]$Shot = '')

$ErrorActionPreference = 'Continue'
$lines = New-Object System.Collections.ArrayList

function Log([string]$m) { [void]$lines.Add($m) }

$src = @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class CW {
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc cb, IntPtr p);
  public delegate bool EnumWindowsProc(IntPtr h, IntPtr p);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L; public int T; public int R; public int B; }
}
"@
Add-Type -TypeDefinition $src

$pids = @(Get-Process RobloxPlayerBeta -EA 0 | Select-Object -ExpandProperty Id)
Log ("roblox_pids=" + ($pids -join ','))

$found = New-Object System.Collections.ArrayList
$cb = [CW+EnumWindowsProc]{
  param($h, $p)
  $wp = 0
  [void][CW]::GetWindowThreadProcessId($h, [ref]$wp)
  $t = New-Object System.Text.StringBuilder 512
  [void][CW]::GetWindowText($h, $t, 512)
  $c = New-Object System.Text.StringBuilder 256
  [void][CW]::GetClassName($h, $c, 256)
  $r = New-Object CW+RECT
  [void][CW]::GetWindowRect($h, [ref]$r)
  $vis = [CW]::IsWindowVisible($h)
  $ico = [CW]::IsIconic($h)
  if ($pids -contains [int]$wp) {
    [void]$found.Add([pscustomobject]@{
      Hwnd = [int64]$h; Pid = [int]$wp; Class = $c.ToString(); Title = $t.ToString();
      Vis = $vis; Min = $ico; W = ($r.R - $r.L); H = ($r.B - $r.T); X = $r.L; Y = $r.T
    })
  }
  return $true
}
[void][CW]::EnumWindows($cb, [IntPtr]::Zero)

foreach ($w in $found) {
  Log ("win hwnd=$($w.Hwnd) pid=$($w.Pid) vis=$($w.Vis) min=$($w.Min) rect=$($w.W)x$($w.H)@$($w.X),$($w.Y) class='$($w.Class)' title='$($w.Title)'")
}

if ($Front) {
  $best = $found | Where-Object { $_.W -gt 400 -and $_.H -gt 300 } | Sort-Object { $_.W * $_.H } -Descending | Select-Object -First 1
  if (-not $best) { $best = $found | Sort-Object { $_.W * $_.H } -Descending | Select-Object -First 1 }
  if ($best) {
    $h = [IntPtr]$best.Hwnd
    if ($best.Min) { [void][CW]::ShowWindow($h, 9) } else { [void][CW]::ShowWindow($h, 5) }
    Start-Sleep -Milliseconds 400
    [void][CW]::SetForegroundWindow($h)
    Start-Sleep -Milliseconds 600
    Log ("fronted hwnd=$($best.Hwnd) class='$($best.Class)'")
  } else { Log 'fronted none' }
}

$lines -join "`r`n" | Set-Content -Path $Out -Encoding UTF8

if ($Shot) {
  Add-Type -AssemblyName System.Windows.Forms
  Add-Type -AssemblyName System.Drawing
  $b = New-Object System.Drawing.Bitmap 1920, 1080
  $g = [System.Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($Shot)
  $g.Dispose(); $b.Dispose()
}
