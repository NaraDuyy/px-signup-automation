Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName WindowsBase

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Mouse {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
"@

$holdMs = 7000
if ($args.Count -ge 1) { $holdMs = [int]$args[0] }

$proc = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $proc) { "no client window"; exit 1 }
[void][Mouse]::SetForegroundWindow($proc.MainWindowHandle)

$root = [System.Windows.Automation.AutomationElement]::FromHandle($proc.MainWindowHandle)
$cond = New-Object System.Windows.Automation.AndCondition(
    (New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
        [System.Windows.Automation.ControlType]::Button)),
    (New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::NameProperty, "Press and hold")))

$el = $null
for ($i = 0; $i -lt 30 -and -not $el; $i++) {
    try { $el = $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $cond) } catch {}
    if (-not $el) { Start-Sleep -Milliseconds 500 }
}
if (-not $el) { "button not found"; exit 2 }

$r = $el.Current.BoundingRectangle
$x = [int]($r.X + $r.Width / 2)
$y = [int]($r.Y + $r.Height / 2)
"holding at $x,$y for ${holdMs}ms (rect $([int]$r.X),$([int]$r.Y) $([int]$r.Width)x$([int]$r.Height))"
[void][Mouse]::SetCursorPos($x, $y)
Start-Sleep -Milliseconds 250
[Mouse]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds $holdMs
[Mouse]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
"released"
