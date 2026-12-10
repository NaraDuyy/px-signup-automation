$log = 'C:\px-signup\e5.txt'
"start " + (Get-Date -Format 'HH:mm:ss') | Out-File $log -Encoding ascii
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W6 {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
}
"@
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
[W6]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 700
"fg_same=" + ([W6]::GetForegroundWindow() -eq $p.MainWindowHandle) | Out-File $log -Append -Encoding ascii
function Shot($path) {
    $b = New-Object Drawing.Bitmap 1920, 1080
    $g = [Drawing.Graphics]::FromImage($b)
    $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
    $b.Save($path)
    $g.Dispose(); $b.Dispose()
}
[W6]::SetCursorPos(642, 582) | Out-Null
Start-Sleep -Seconds 2
Shot 'C:\px-signup\e5_hover.png'
"hover_shot" | Out-File $log -Append -Encoding ascii
[W6]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 180
[W6]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Seconds 6
Shot 'C:\px-signup\e5_click.png'
"click_shot" | Out-File $log -Append -Encoding ascii
$conns = Get-NetTCPConnection -OwningProcess $p.Id -ErrorAction SilentlyContinue |
         Select-Object -First 8 RemoteAddress, RemotePort, State
foreach ($c in $conns) { "conn " + $c.RemoteAddress + ":" + $c.RemotePort + " " + $c.State | Out-File $log -Append -Encoding ascii }
"done" | Out-File $log -Append -Encoding ascii
