$log = 'C:\px-signup\f7.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WE {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
"@
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
[WE]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 600
$cx = 802; $cy = 540
function DragDown {
    [WE]::SetCursorPos($cx, $cy) | Out-Null
    Start-Sleep -Milliseconds 120
    [WE]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 120
    for ($k = 1; $k -le 4; $k++) {
        [WE]::SetCursorPos($cx, $cy + (11 * $k)) | Out-Null
        Start-Sleep -Milliseconds 40
    }
    [WE]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 320
}
for ($n = 0; $n -lt 16; $n++) { DragDown }
Start-Sleep -Milliseconds 800
$b = New-Object Drawing.Bitmap 826, 700
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(234, 200, 0, 0, $b.Size)
$b.Save('C:\px-signup\k_year.png')
$g.Dispose(); $b.Dispose()
"16 drags"
