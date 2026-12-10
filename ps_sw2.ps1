$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\sw2.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class SW2 {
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
  $fg = [SW2]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [SW2]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [SW2]::GetCurrentThreadId()
    [SW2]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [SW2]::BringWindowToTop($h) | Out-Null
    [SW2]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 180
    [SW2]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 250
}
$script:hwnd = [IntPtr]::Zero
$cb = [SW2+EnumProc]{
    param($h, $l)
    if (-not [SW2]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [SW2]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[SW2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
Front $h
function DragOnce([int]$from, [int]$to) {
    [SW2]::SetCursorPos(1072, 470) | Out-Null
    Start-Sleep -Milliseconds 220
    [SW2]::SetCursorPos(1072, $from) | Out-Null
    Start-Sleep -Milliseconds 220
    [SW2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 140
    for ($y = $from; $y -le $to; $y += 8) {
      [SW2]::SetCursorPos(1072, $y) | Out-Null
      Start-Sleep -Milliseconds 35
    }
    [SW2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 900
}
# one long drag fully inside the wheel, to see if distance matters
DragOnce 480 585
Start-Sleep -Milliseconds 700
Shot 'C:\px-signup\g1.png'
# two short repeated drags, releasing inside
DragOnce 480 540
Start-Sleep -Milliseconds 400
DragOnce 480 540
Start-Sleep -Milliseconds 700
Shot 'C:\px-signup\g2.png'
"swipes done" | Out-File $out -Encoding ascii
