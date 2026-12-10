$log = 'C:\px-signup\f6.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WD {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
"@
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
[WD]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 600
$cx = 802; $cy = 540
[WD]::SetCursorPos($cx, $cy) | Out-Null
Start-Sleep -Milliseconds 300
[WD]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 200
for ($i = 1; $i -le 12; $i++) {
    [WD]::SetCursorPos($cx, $cy - (30 * $i)) | Out-Null
    Start-Sleep -Milliseconds 45
}
Start-Sleep -Milliseconds 200
[WD]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 900
$b = New-Object Drawing.Bitmap 826, 700
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(234, 200, 0, 0, $b.Size)
$b.Save('C:\px-signup\j_year.png')
$g.Dispose(); $b.Dispose()
"dragged"
