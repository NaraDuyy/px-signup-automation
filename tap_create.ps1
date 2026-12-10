$log = 'C:\px-signup\e3.txt'
"start " + (Get-Date -Format 'HH:mm:ss') | Out-File $log -Encoding ascii
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W4 {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
}
"@
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
[W4]::ShowWindow($p.MainWindowHandle, 9) | Out-Null
Start-Sleep -Milliseconds 500
[W4]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 800
[W4]::SetCursorPos(638, 584) | Out-Null
Start-Sleep -Milliseconds 400
[W4]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 90
[W4]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
"clicked 638,584" | Out-File $log -Append -Encoding ascii
Start-Sleep -Seconds 9
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\e3.png')
$g.Dispose(); $b.Dispose()
"shot=ok" | Out-File $log -Append -Encoding ascii
