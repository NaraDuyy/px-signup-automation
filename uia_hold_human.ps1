Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName WindowsBase

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class M3 {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  public struct POINT { public int X; public int Y; }
}
"@

function Get-Btn($root) {
  $cond = New-Object System.Windows.Automation.AndCondition(
    (New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
        [System.Windows.Automation.ControlType]::Button)),
    (New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::NameProperty, "Press and hold")))
  try { return $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $cond) } catch { return $null }
}

$proc = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $proc) { "no client window"; exit 1 }
[void][M3]::SetForegroundWindow($proc.MainWindowHandle)
Start-Sleep -Milliseconds (Get-Random -Minimum 400 -Maximum 900)
$root = [System.Windows.Automation.AutomationElement]::FromHandle($proc.MainWindowHandle)

$el = $null
for ($w = 0; $w -lt 60 -and -not $el; $w++) {
    $el = Get-Btn $root
    if (-not $el) { Start-Sleep -Milliseconds 500 }
}
if (-not $el) { "button not present after 30s"; exit 2 }

$r = $el.Current.BoundingRectangle
$tx = [int]($r.X + $r.Width / 2 + (Get-Random -Minimum -20 -Maximum 20))
$ty = [int]($r.Y + $r.Height / 2 + (Get-Random -Minimum -8 -Maximum 8))

$p = New-Object M3+POINT
[void][M3]::GetCursorPos([ref]$p)
$sx = $p.X; $sy = $p.Y
$steps = Get-Random -Minimum 18 -Maximum 30
for ($i = 1; $i -le $steps; $i++) {
    $t = $i / $steps
    $e = $t * $t * (3 - 2 * $t)                 # smoothstep
    $x = [int]($sx + ($tx - $sx) * $e + (Get-Random -Minimum -2 -Maximum 2))
    $y = [int]($sy + ($ty - $sy) * $e + (Get-Random -Minimum -2 -Maximum 2))
    [void][M3]::SetCursorPos($x, $y)
    Start-Sleep -Milliseconds (Get-Random -Minimum 12 -Maximum 34)
}
Start-Sleep -Milliseconds (Get-Random -Minimum 180 -Maximum 420)
[M3]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
"pressed at $tx,$ty"

$gone = $false
$deadline = (Get-Date).AddSeconds(14)
while ((Get-Date) -lt $deadline) {
    Start-Sleep -Milliseconds (Get-Random -Minimum 220 -Maximum 480)
    # tremor while held
    [void][M3]::SetCursorPos($tx + (Get-Random -Minimum -1 -Maximum 2), $ty + (Get-Random -Minimum -1 -Maximum 2))
    if (-not (Get-Btn $root)) { $gone = $true; break }
}
[M3]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
"button disappeared=$gone"
