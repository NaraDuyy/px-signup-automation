$log = 'C:\px-signup\f9.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WG {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
"@
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
[WG]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 700
$x = 802
function LongDragDown {
    [WG]::SetCursorPos($x, 400) | Out-Null
    Start-Sleep -Milliseconds 130
    [WG]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 130
    for ($k = 1; $k -le 12; $k++) {
        [WG]::SetCursorPos($x, 400 + (30 * $k)) | Out-Null
        Start-Sleep -Milliseconds 38
    }
    [WG]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 330
}
for ($n = 0; $n -lt 16; $n++) { LongDragDown }
Start-Sleep -Milliseconds 700
$b = New-Object Drawing.Bitmap 826, 700
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(234, 200, 0, 0, $b.Size)
$b.Save('C:\px-signup\m_year.png')
$g.Dispose(); $b.Dispose()
"16 long drags down"
