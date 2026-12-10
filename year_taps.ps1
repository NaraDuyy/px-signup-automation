$log = 'C:\px-signup\f12.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WJ {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
"@
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
[WJ]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 700
function Tap($x, $y) {
    [WJ]::SetCursorPos($x, $y) | Out-Null
    Start-Sleep -Milliseconds 200
    [WJ]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 90
    [WJ]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 400
}
Tap 802 440
Tap 802 440
Tap 802 440
Start-Sleep -Milliseconds 600
$b = New-Object Drawing.Bitmap 826, 700
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(234, 200, 0, 0, $b.Size)
$b.Save('C:\px-signup\p_taps.png')
$g.Dispose(); $b.Dispose()
"3 taps above"
