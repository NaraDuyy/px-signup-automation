$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\tap2.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class TP {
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
  $fg = [TP]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [TP]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [TP]::GetCurrentThreadId()
    [TP]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [TP]::BringWindowToTop($h) | Out-Null
    [TP]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 180
    [TP]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 250
}
function Tap2([int]$x, [int]$y) {
  [TP]::SetCursorPos($x - 20, $y - 10) | Out-Null
  Start-Sleep -Milliseconds 220
  [TP]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 420
  [TP]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [TP]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 380
  [TP]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [TP]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 850
}
$script:hwnd = [IntPtr]::Zero
$cb = [TP+EnumProc]{
    param($h, $l)
    if (-not [TP]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [TP]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[TP]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
Front $h
# tap the 2019 row (just below the selected 2020) once, as a double-tap
Tap2 1072 516
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\t2.png'
"tap done" | Out-File $out -Encoding ascii
