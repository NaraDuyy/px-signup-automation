$out = 'C:\px-signup\year.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class YR {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
}
"@
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path)
  $g.Dispose(); $b.Dispose()
}
function Front([IntPtr]$h) {
  $fg = [YR]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [YR]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [YR]::GetCurrentThreadId()
    [YR]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [YR]::BringWindowToTop($h) | Out-Null
    [YR]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 180
    [YR]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 250
}
$script:hwnd = [IntPtr]::Zero
$cb = [YR+EnumProc]{
    param($h, $l)
    if (-not [YR]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [YR]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[YR]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
Front $h
# position update click on the year cell, then wheel
[YR]::SetCursorPos(1072, 470) | Out-Null
Start-Sleep -Milliseconds 250
[YR]::SetCursorPos(1072, 502) | Out-Null
Start-Sleep -Milliseconds 500
[YR]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 120
[YR]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 900
for ($i = 0; $i -lt 3; $i++) {
  [YR]::mouse_event(0x0800, 0, 0, [uint32](-120), [IntPtr]::Zero)
  Start-Sleep -Milliseconds 300
}
Start-Sleep -Milliseconds 1000
Shot 'C:\px-signup\y1.png'
# drag fallback: press on the year cell, pull down 260 px in steps, release
[YR]::SetCursorPos(1072, 470) | Out-Null
Start-Sleep -Milliseconds 300
[YR]::SetCursorPos(1072, 490) | Out-Null
Start-Sleep -Milliseconds 300
[YR]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 200
for ($y = 490; $y -le 750; $y += 20) {
  [YR]::SetCursorPos(1072, $y) | Out-Null
  Start-Sleep -Milliseconds 45
}
Start-Sleep -Milliseconds 250
[YR]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 1500
Shot 'C:\px-signup\y2.png'
"done" | Out-File $out -Encoding ascii
