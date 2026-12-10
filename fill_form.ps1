$log = 'C:\px-signup\f1.txt'
"start " + (Get-Date -Format 'HH:mm:ss') | Out-File $log -Encoding ascii
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W8 {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
"@
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
[W8]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 800
function Tap($x, $y) {
    [W8]::SetCursorPos($x, $y) | Out-Null
    Start-Sleep -Milliseconds 300
    [W8]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 90
    [W8]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 500
}
function Shot($path) {
    $b = New-Object Drawing.Bitmap 826, 700
    $g = [Drawing.Graphics]::FromImage($b)
    $g.CopyFromScreen(234, 200, 0, 0, $b.Size)
    $b.Save($path)
    $g.Dispose(); $b.Dispose()
}
Tap 642 455
[System.Windows.Forms.SendKeys]::SendWait('01152005')
Start-Sleep -Milliseconds 700
Shot 'C:\px-signup\f_dob.png'
"dob_sent" | Out-File $log -Append -Encoding ascii
Tap 642 527
[System.Windows.Forms.SendKeys]::SendWait('RvnKade2711')
Start-Sleep -Milliseconds 700
Tap 642 600
[System.Windows.Forms.SendKeys]::SendWait('Tz9Kq2mW')
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\f_filled.png'
"filled" | Out-File $log -Append -Encoding ascii
"done" | Out-File $log -Append -Encoding ascii
