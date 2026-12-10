$log = 'C:\px-signup\f11.txt'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WI {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
"@
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
[WI]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 700
function Tap($x, $y) {
    [WI]::SetCursorPos($x, $y) | Out-Null
    Start-Sleep -Milliseconds 220
    [WI]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 90
    [WI]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 420
}
function Shot($path) {
    $b = New-Object Drawing.Bitmap 826, 700
    $g = [Drawing.Graphics]::FromImage($b)
    $g.CopyFromScreen(234, 200, 0, 0, $b.Size)
    $b.Save($path)
    $g.Dispose(); $b.Dispose()
}
Tap 802 540
[System.Windows.Forms.SendKeys]::SendWait('{HOME}')
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\o_home.png'
"home_sent" | Out-File $log -Encoding ascii
Tap 802 540
[System.Windows.Forms.SendKeys]::SendWait('2005')
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\o_type.png'
"type_sent" | Out-File $log -Append -Encoding ascii
