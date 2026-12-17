# arrange20.ps1 - tile the 20 LDPlayer windows 10 per row (2 rows) on the primary screen.
# Must run in the interactive desktop session (schtasks /it) - windows live there.
$out = 'C:\px-signup\arrange20.txt'
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W32a {
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hWnd, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT r);
  public struct RECT { public int L, T, R, B; }
}
"@

('arrange ' + (Get-Date -Format 'HH:mm:ss')) | Out-File $out -Encoding ascii
$map = @{}
foreach ($ln in (& $lc list2 2>$null)) {
  $f = $ln.Split(',')
  if ($f.Count -ge 2) { $map[$f[1]] = [int]$f[0] }
}
$wa = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$cols = 10
$rows = 2
$cw = [Math]::Floor($wa.Width / $cols)
$ch = [Math]::Floor($wa.Height / $rows)
('screen workarea ' + $wa.Width + 'x' + $wa.Height + ' cell ' + $cw + 'x' + $ch) | Out-File $out -Append -Encoding ascii

$moved = 0
$seen = @{}
$procs = Get-Process dnplayer -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
foreach ($p in $procs) {
  $t = $p.MainWindowTitle
  if (-not $map.ContainsKey($t)) { continue }
  $idx = $map[$t]
  $col = $idx % $cols
  $row = [Math]::Floor($idx / $cols)
  $x = $wa.X + $col * $cw
  $y = $wa.Y + $row * $ch
  [W32a]::SetWindowPos($p.MainWindowHandle, [IntPtr]::Zero, $x, $y, $cw, $ch, 0x0004 -bor 0x0010) | Out-Null
  $moved++
  $seen[$idx] = $t
  Start-Sleep -Milliseconds 120
}
('moved: ' + $moved + ' / 20') | Out-File $out -Append -Encoding ascii
Start-Sleep -Milliseconds 800
foreach ($p in (Get-Process dnplayer -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 })) {
  $r = New-Object W32a+RECT
  [W32a]::GetWindowRect($p.MainWindowHandle, [ref]$r) | Out-Null
  ('rect ' + $p.MainWindowTitle + ' ' + $r.L + ',' + $r.T + ' ' + ($r.R - $r.L) + 'x' + ($r.B - $r.T)) | Out-File $out -Append -Encoding ascii
}
'done' | Out-File $out -Append -Encoding ascii
