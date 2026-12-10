$log = 'C:\px-signup\e1.txt'
"start " + (Get-Date -Format 'HH:mm:ss') | Out-File $log -Encoding ascii
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Mk2 {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
}
"@
[Mk2]::SetCursorPos(958, 464) | Out-Null
Start-Sleep -Milliseconds 400
[Mk2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 90
[Mk2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
"clicked" | Out-File $log -Append -Encoding ascii
Start-Sleep -Seconds 9
try {
    $b = New-Object Drawing.Bitmap 1920, 1080
    $g = [Drawing.Graphics]::FromImage($b)
    $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
    $b.Save('C:\px-signup\e1.png')
    $g.Dispose(); $b.Dispose()
    "shot=ok" | Out-File $log -Append -Encoding ascii
} catch {
    ("shot_err " + $_.Exception.Message) | Out-File $log -Append -Encoding ascii
}
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | ForEach-Object {
    ("  pid=" + $_.Id + " title=[" + $_.MainWindowTitle + "]") | Out-File $log -Append -Encoding ascii
}
"done" | Out-File $log -Append -Encoding ascii
