param([string]$Title = "Roblox Signup (WebView2 host) :9231", [int]$TimeoutSec = 25, [int]$HostPid = 0)

Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName WindowsBase

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class MH {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindowW(string c, string t);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
  public struct POINT { public int X; public int Y; }
}
"@

$hwnd = [IntPtr]::Zero
if ($HostPid -gt 0) {
    $proc = Get-Process -Id $HostPid -ErrorAction SilentlyContinue
    if ($proc) { $hwnd = $proc.MainWindowHandle }
}
if ($hwnd -eq [IntPtr]::Zero) {
    # fall back: find any top-level window whose title contains "WebView2 host"
    $found = Get-Process | Where-Object { $_.MainWindowTitle -like "*WebView2 host*" } | Select-Object -First 1
    if ($found) { $hwnd = $found.MainWindowHandle }
}
if ($hwnd -eq [IntPtr]::Zero) { "window not found: $Title"; exit 1 }
[void][MH]::SetForegroundWindow($hwnd)
Start-Sleep -Milliseconds (Get-Random -Minimum 300 -Maximum 700)
$root = [System.Windows.Automation.AutomationElement]::FromHandle($hwnd)

function Get-HoldButton($r) {
  $cond = New-Object System.Windows.Automation.AndCondition(
    (New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
        [System.Windows.Automation.ControlType]::Button)),
    (New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::NameProperty, "Press and hold")))
  try { return $r.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $cond) } catch { return $null }
}

$el = $null
$deadline = (Get-Date).AddSeconds($TimeoutSec)
while ((Get-Date) -lt $deadline -and -not $el) {
    $el = Get-HoldButton $root
    if (-not $el) { Start-Sleep -Milliseconds 400 }
}
if (-not $el) { "hold button not present"; exit 2 }

$r = $el.Current.BoundingRectangle
# UIA BoundingRectangle is already in SCREEN coordinates.
$tx = [int]($r.X + $r.Width / 2 + (Get-Random -Minimum -18 -Maximum 18))
$ty = [int]($r.Y + $r.Height / 2 + (Get-Random -Minimum -8 -Maximum 8))

$p = New-Object MH+POINT
[void][MH]::GetCursorPos([ref]$p)
$sx = $p.X; $sy = $p.Y
$steps = Get-Random -Minimum 16 -Maximum 26
for ($i = 1; $i -le $steps; $i++) {
    $t = $i / $steps
    $e = $t * $t * (3 - 2 * $t)
    [void][MH]::SetCursorPos(
        [int]($sx + ($tx - $sx) * $e + (Get-Random -Minimum -2 -Maximum 2)),
        [int]($sy + ($ty - $sy) * $e + (Get-Random -Minimum -2 -Maximum 2)))
    Start-Sleep -Milliseconds (Get-Random -Minimum 12 -Maximum 30)
}
Start-Sleep -Milliseconds (Get-Random -Minimum 150 -Maximum 380)
[MH]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
"pressed at $tx,$ty"

$gone = $false
$end = (Get-Date).AddSeconds(15)
while ((Get-Date) -lt $end) {
    Start-Sleep -Milliseconds (Get-Random -Minimum 220 -Maximum 460)
    [void][MH]::SetCursorPos($tx + (Get-Random -Minimum -1 -Maximum 2), $ty + (Get-Random -Minimum -1 -Maximum 2))
    if (-not (Get-HoldButton $root)) { $gone = $true; break }
}
[MH]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
"button disappeared=$gone"
