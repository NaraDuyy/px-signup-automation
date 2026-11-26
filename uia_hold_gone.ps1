Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName WindowsBase

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Mouse2 {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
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
[void][Mouse2]::SetForegroundWindow($proc.MainWindowHandle)
$root = [System.Windows.Automation.AutomationElement]::FromHandle($proc.MainWindowHandle)

$el = $null
for ($w = 0; $w -lt 60 -and -not $el; $w++) {
    $el = Get-Btn $root
    if (-not $el) { Start-Sleep -Milliseconds 500 }
}
if (-not $el) { "button not present after 30s"; exit 2 }
$r = $el.Current.BoundingRectangle
$x = [int]($r.X + $r.Width / 2); $y = [int]($r.Y + $r.Height / 2)
"press at $x,$y"
[void][Mouse2]::SetCursorPos($x, $y)
Start-Sleep -Milliseconds 200
[Mouse2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)

$gone = $false
for ($i = 0; $i -lt 40; $i++) {      # up to 20s
    Start-Sleep -Milliseconds 500
    $cur = Get-Btn $root
    if (-not $cur) { $gone = $true; break }
}
[Mouse2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
"button disappeared=$gone after approx $([int]($i/2))s"
