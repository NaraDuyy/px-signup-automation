$log = 'C:\px-signup\f14.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WL {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
"@
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
[WL]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 700
function Drag($y1, $y2) {
    [WL]::SetCursorPos(802, $y1) | Out-Null
    Start-Sleep -Milliseconds 140
    [WL]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 140
    for ($k = 1; $k -le 12; $k++) {
        [WL]::SetCursorPos(802, $y1 + [int](($y2 - $y1) * $k / 12)) | Out-Null
        Start-Sleep -Milliseconds 35
    }
    [WL]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 380
}
for ($n = 0; $n -lt 13; $n++) { Drag 300 620 }
Start-Sleep -Milliseconds 700
$b = New-Object Drawing.Bitmap 826, 700
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(234, 200, 0, 0, $b.Size)
$b.Save('C:\px-signup\r_year.png')
$g.Dispose(); $b.Dispose()
"13 drags"
