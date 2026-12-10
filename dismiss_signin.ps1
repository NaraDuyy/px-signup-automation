Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Mk {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
}
"@
function Click($x, $y) {
    [Mk]::SetCursorPos($x, $y) | Out-Null
    Start-Sleep -Milliseconds 350
    [Mk]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 80
    [Mk]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 400
}
function Shot($p) {
    $b = New-Object Drawing.Bitmap 1920, 1080
    $g = [Drawing.Graphics]::FromImage($b)
    $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
    $b.Save($p)
    $g.Dispose(); $b.Dispose()
}
Click 958 476
Start-Sleep -Seconds 2
Shot 'C:\px-signup\d1.png'
Click 958 528
Start-Sleep -Seconds 8
Shot 'C:\px-signup\d2.png'
"done"
