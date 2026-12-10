param([int]$X = 958, [int]$Y = 476, [string]$Shot = 'C:\px-signup\click1.png', [int]$Wait = 4)
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class M {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
}
"@
[M]::SetCursorPos($X, $Y) | Out-Null
Start-Sleep -Milliseconds 400
[M]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 90
[M]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
"clicked " + $X + "," + $Y
Start-Sleep -Seconds $Wait
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save($Shot)
$g.Dispose(); $b.Dispose()
"saved " + $Shot
