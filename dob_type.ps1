$log = 'C:\px-signup\f4.txt'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WB {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
}
"@
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
[WB]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 600
"fg_ok=" + ([WB]::GetForegroundWindow() -eq $p.MainWindowHandle) | Out-File $log -Encoding ascii
function Tap($x, $y) {
    [WB]::SetCursorPos($x, $y) | Out-Null
    Start-Sleep -Milliseconds 250
    [WB]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 90
    [WB]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 500
}
function Shot($path) {
    $b = New-Object Drawing.Bitmap 826, 700
    $g = [Drawing.Graphics]::FromImage($b)
    $g.CopyFromScreen(234, 200, 0, 0, $b.Size)
    $b.Save($path)
    $g.Dispose(); $b.Dispose()
}
Tap 424 395
Start-Sleep -Milliseconds 400
[System.Windows.Forms.SendKeys]::SendWait('01/01/2005')
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\h_dob.png'
"dob_typed" | Out-File $log -Append -Encoding ascii
"done" | Out-File $log -Append -Encoding ascii
