$log = 'C:\px-signup\flow.txt'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WP {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
}
"@
function Shot($path) {
    $b = New-Object Drawing.Bitmap 1000, 800
    $g = [Drawing.Graphics]::FromImage($b)
    $g.CopyFromScreen(200, 180, 0, 0, $b.Size)
    $b.Save($path)
    $g.Dispose(); $b.Dispose()
}
function Focus {
    $pp = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
    $app = $pp.MainWindowHandle
    [WP]::ShowWindow($app, 9) | Out-Null
    $fg = [WP]::GetForegroundWindow()
    $fpid = 0
    $ftid = [WP]::GetWindowThreadProcessId($fg, [ref]$fpid)
    $mtid = [WP]::GetCurrentThreadId()
    [WP]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [WP]::BringWindowToTop($app) | Out-Null
    [WP]::SetForegroundWindow($app) | Out-Null
    Start-Sleep -Milliseconds 250
    [WP]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 500
}
function Tap($x, $y) {
    [WP]::SetCursorPos($x, $y) | Out-Null
    Start-Sleep -Milliseconds 230
    [WP]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 85
    [WP]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 400
}
function DragY($x, $y1, $y2) {
    [WP]::SetCursorPos($x, $y1) | Out-Null
    Start-Sleep -Milliseconds 130
    [WP]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 130
    for ($k = 1; $k -le 12; $k++) {
        [WP]::SetCursorPos($x, $y1 + [int](($y2 - $y1) * $k / 12)) | Out-Null
        Start-Sleep -Milliseconds 32
    }
    [WP]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 360
}
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 3
$v = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\Versions') -Directory -ErrorAction SilentlyContinue |
     Sort-Object LastWriteTime -Descending | Select-Object -First 1
$exe = Join-Path $v.FullName 'RobloxPlayerBeta.exe'
Start-Process -FilePath $exe
"relaunched " + $exe | Out-File $log -Encoding ascii
Start-Sleep -Seconds 30
Focus
Shot 'C:\px-signup\a1_land.png'
Tap 642 582
Start-Sleep -Seconds 7
Shot 'C:\px-signup\a2_form.png'
Tap 642 455
Start-Sleep -Seconds 3
Shot 'C:\px-signup\a3_picker.png'
for ($n = 0; $n -lt 15; $n++) { DragY 802 300 620 }
Start-Sleep -Milliseconds 600
Shot 'C:\px-signup\a4_year.png'
Tap 642 640
Start-Sleep -Seconds 2
Shot 'C:\px-signup\a5_dob.png'
Tap 642 467
Start-Sleep -Milliseconds 500
foreach ($ch in 'RvnKade2711'.ToCharArray()) {
    [System.Windows.Forms.SendKeys]::SendWait($ch)
    Start-Sleep -Milliseconds 65
}
Start-Sleep -Milliseconds 500
Tap 642 547
Start-Sleep -Milliseconds 500
foreach ($ch in 'Tz9Kq2mW'.ToCharArray()) {
    [System.Windows.Forms.SendKeys]::SendWait($ch)
    Start-Sleep -Milliseconds 65
}
Start-Sleep -Milliseconds 700
Shot 'C:\px-signup\a6_filled.png'
"filled" | Out-File $log -Append -Encoding ascii
