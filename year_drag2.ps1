$log = 'C:\px-signup\f13.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WK {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
"@
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
[WK]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 700
function Drag($y1, $y2) {
    [WK]::SetCursorPos(802, $y1) | Out-Null
    Start-Sleep -Milliseconds 150
    [WK]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 150
    $steps = 12
    for ($k = 1; $k -le $steps; $k++) {
        $y = $y1 + [int](($y2 - $y1) * $k / $steps)
        [WK]::SetCursorPos(802, $y) | Out-Null
        Start-Sleep -Milliseconds 35
    }
    [WK]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 400
}
Drag 300 620
Drag 300 620
Drag 300 620
Start-Sleep -Milliseconds 600
$b = New-Object Drawing.Bitmap 826, 700
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(234, 200, 0, 0, $b.Size)
$b.Save('C:\px-signup\q_drag.png')
$g.Dispose(); $b.Dispose()
"3 inside drags"
