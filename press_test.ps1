$log = 'C:\px-signup\e7.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W7 {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
"@
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
[W7]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 700
function Shot($path) {
    $b = New-Object Drawing.Bitmap 826, 700
    $g = [Drawing.Graphics]::FromImage($b)
    $g.CopyFromScreen(234, 200, 0, 0, $b.Size)
    $b.Save($path)
    $g.Dispose(); $b.Dispose()
}
Shot 'C:\px-signup\q0_rest.png'
[W7]::SetCursorPos(642, 582) | Out-Null
Start-Sleep -Milliseconds 600
Shot 'C:\px-signup\q1_hover.png'
[W7]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 350
Shot 'C:\px-signup\q2_down.png'
Start-Sleep -Milliseconds 250
[W7]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 500
Shot 'C:\px-signup\q3_after.png'
$h = @('q0_rest', 'q1_hover', 'q2_down', 'q3_after') | ForEach-Object {
    $path = "C:\px-signup\$_.png"
    (Get-FileHash $path -Algorithm SHA1).Hash.Substring(0, 10) + "  " + $_
}
$h | Out-File $log -Encoding ascii
"done" | Out-File $log -Append -Encoding ascii
