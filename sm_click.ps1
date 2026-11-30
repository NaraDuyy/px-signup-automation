Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Ms {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
}
"@
$AE = [System.Windows.Automation.AutomationElement]

function Click-Name($root, $name) {
  $all = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
  foreach ($el in $all) {
    if ($el.Current.Name -eq $name) {
      $r = $el.Current.BoundingRectangle
      if ($r.Width -gt 0) {
        $x = [int]($r.X + $r.Width/2); $y = [int]($r.Y + $r.Height/2)
        [void][Ms]::SetCursorPos($x,$y); Start-Sleep -Milliseconds 250
        [Ms]::mouse_event(0x0002,0,0,0,[IntPtr]::Zero); Start-Sleep -Milliseconds 60
        [Ms]::mouse_event(0x0004,0,0,0,[IntPtr]::Zero)
        return "clicked '$name' at $x,$y"
      }
    }
  }
  return "not found: $name"
}

$warn = Get-Process | Where-Object { $_.MainWindowTitle -match "ServiceManager" -and $_.Id -ne (Get-Process ServiceManager -EA SilentlyContinue | Select-Object -First 1).Id } | Select-Object -First 1
if ($warn) {
  $wr = $AE::FromHandle($warn.MainWindowHandle)
  Click-Name $wr "OK"
  Start-Sleep -Seconds 2
}
$sm = Get-Process ServiceManager -EA SilentlyContinue | Select-Object -First 1
$root = $AE::FromHandle($sm.MainWindowHandle)
Click-Name $root "Import configuration from profile file to service..."
