$log = 'C:\px-signup\f5.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WC {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
"@
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
[WC]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 600
[WC]::SetCursorPos(802, 540) | Out-Null
Start-Sleep -Milliseconds 400
for ($i = 0; $i -lt 15; $i++) {
    [WC]::mouse_event(0x0800, 0, 0, 120, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 140
}
Start-Sleep -Milliseconds 800
$b = New-Object Drawing.Bitmap 826, 700
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(234, 200, 0, 0, $b.Size)
$b.Save('C:\px-signup\i_year.png')
$g.Dispose(); $b.Dispose()
"scrolled"
