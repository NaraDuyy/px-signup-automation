$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\fix2.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class FX {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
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
  $fg = [FX]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [FX]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [FX]::GetCurrentThreadId()
    [FX]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [FX]::BringWindowToTop($h) | Out-Null
    [FX]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 180
    [FX]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 220
}
function MoveRel([int]$tx, [int]$ty) {
  [FX]::SetCursorPos(5, 5) | Out-Null
  Start-Sleep -Milliseconds 200
  $cur = New-Object FX+POINT
  [FX]::GetCursorPos([ref]$cur) | Out-Null
  $x = $cur.X; $y = $cur.Y
  $guard = 0
  while ((($x - $tx) -ne 0 -or ($y - $ty) -ne 0) -and $guard -lt 300) {
    $dx = [Math]::Max(-25, [Math]::Min(25, $tx - $x))
    $dy = [Math]::Max(-25, [Math]::Min(25, $ty - $y))
    [FX]::mouse_event(0x0001, [uint32]$dx, [uint32]$dy, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 10
    [FX]::GetCursorPos([ref]$cur) | Out-Null
    $x = $cur.X; $y = $cur.Y
    $guard++
  }
  Start-Sleep -Milliseconds 250
  return ("$x,$y,g$guard")
}
function Click() {
  [FX]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 120
  [FX]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 700
}
$script:hwnd = [IntPtr]::Zero
$cb = [FX+EnumProc]{
    param($h, $l)
    if (-not [FX]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [FX]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[FX]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
$r = New-Object FX+RECT
[FX]::GetWindowRect($h, [ref]$r) | Out-Null
"rect_before=" + $r.L + "," + $r.T + "," + $r.R + "," + $r.B | Out-File $out -Encoding ascii
[FX]::ShowWindow($h, 3) | Out-Null
[FX]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
Start-Sleep -Seconds 2
Front $h
[FX]::GetWindowRect($h, [ref]$r) | Out-Null
"rect_after=" + $r.L + "," + $r.T + "," + $r.R + "," + $r.B | Out-File $out -Append -Encoding ascii
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\x0.png'
$m1 = MoveRel 20 88
Click
Start-Sleep -Milliseconds 1500
Shot 'C:\px-signup\x1.png'
$m2 = MoveRel 960 466
Click
Start-Sleep -Seconds 3
Shot 'C:\px-signup\x2.png'
"m1=$m1 m2=$m2" | Out-File $out -Append -Encoding ascii
