$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\relmov.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class RM {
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
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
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
  $fg = [RM]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [RM]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [RM]::GetCurrentThreadId()
    [RM]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [RM]::BringWindowToTop($h) | Out-Null
    [RM]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 180
    [RM]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 220
}
function MoveRel([int]$tx, [int]$ty) {
  # park at a known screen corner first, then walk there with relative packets
  [RM]::SetCursorPos(5, 5) | Out-Null
  Start-Sleep -Milliseconds 250
  $cur = New-Object RM+POINT
  [RM]::GetCursorPos([ref]$cur) | Out-Null
  $x = $cur.X; $y = $cur.Y
  $guard = 0
  while ((($x - $tx) -ne 0 -or ($y - $ty) -ne 0) -and $guard -lt 400) {
    $dx = [Math]::Max(-25, [Math]::Min(25, $tx - $x))
    $dy = [Math]::Max(-25, [Math]::Min(25, $ty - $y))
    [RM]::mouse_event(0x0001, [uint32]$dx, [uint32]$dy, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 12
    [RM]::GetCursorPos([ref]$cur) | Out-Null
    $x = $cur.X; $y = $cur.Y
    $guard++
  }
  Start-Sleep -Milliseconds 300
  return ("$x,$y guard=$guard")
}
function Click() {
  [RM]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 120
  [RM]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 700
}
$script:hwnd = [IntPtr]::Zero
$cb = [RM+EnumProc]{
    param($h, $l)
    if (-not [RM]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [RM]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[RM]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
Front $h
$r1 = MoveRel 20 88
Click
Start-Sleep -Milliseconds 1200
Shot 'C:\px-signup\e0.png'
$r2 = MoveRel 960 466
Click
Start-Sleep -Seconds 3
Shot 'C:\px-signup\e1.png'
"m1=$r1 m2=$r2" | Out-File $out -Encoding ascii
