$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\sweep.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class SW3 {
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
  $fg = [SW3]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [SW3]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [SW3]::GetCurrentThreadId()
    [SW3]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [SW3]::BringWindowToTop($h) | Out-Null
    [SW3]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 180
    [SW3]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 250
}
function Click1([int]$x, [int]$y) {
  [SW3]::SetCursorPos($x - 25, $y - 12) | Out-Null
  Start-Sleep -Milliseconds 240
  [SW3]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 450
  [SW3]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 420
  [SW3]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 1400
}
$script:hwnd = [IntPtr]::Zero
$cb = [SW3+EnumProc]{
    param($h, $l)
    if (-not [SW3]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [SW3]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[SW3]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
Front $h
Click1 960 600
Shot 'C:\px-signup\s1.png'
Click1 960 618
Shot 'C:\px-signup\s2.png'
Click1 960 636
Shot 'C:\px-signup\s3.png'
Click1 960 654
Shot 'C:\px-signup\s4.png'
"sweep done" | Out-File $out -Encoding ascii
