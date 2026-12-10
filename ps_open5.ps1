$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\open5.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class O5 {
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
  $fg = [O5]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [O5]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [O5]::GetCurrentThreadId()
    [O5]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [O5]::BringWindowToTop($h) | Out-Null
    [O5]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 180
    [O5]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 220
}
function Dbl([IntPtr]$h, [int]$x, [int]$y) {
  Front $h
  [O5]::SetCursorPos($x - 18, $y - 9) | Out-Null
  Start-Sleep -Milliseconds 230
  [O5]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 430
  [O5]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [O5]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 330
  [O5]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [O5]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 1200
}
$script:hwnd = [IntPtr]::Zero
$cb = [O5+EnumProc]{
    param($h, $l)
    if (-not [O5]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [O5]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[O5]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
Front $h
Dbl $h 20 88
Start-Sleep -Seconds 2
Shot 'C:\px-signup\d0.png'
Dbl $h 960 466
Start-Sleep -Seconds 3
Shot 'C:\px-signup\d1.png'
"done" | Out-File $out -Encoding ascii
