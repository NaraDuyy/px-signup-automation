$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\land2.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class L2 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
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
function FocusApp([IntPtr]$h) {
  for ($i = 0; $i -lt 6; $i++) {
    if ([L2]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [L2]::GetForegroundWindow()
    $p = 0
    $ftid = [L2]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [L2]::GetCurrentThreadId()
    [L2]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [L2]::BringWindowToTop($h) | Out-Null
    [L2]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 120
    [L2]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 250
  }
  return ([L2]::GetForegroundWindow() -eq $h)
}
function Click([IntPtr]$h, [int]$x, [int]$y) {
  [L2]::SetCursorPos($x - 25, $y - 12) | Out-Null
  Start-Sleep -Milliseconds 170
  [L2]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 280
  [void](FocusApp $h)
  [L2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [L2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
try {
    Start-Sleep -Milliseconds 1200
    $script:hwnd = [IntPtr]::Zero
    $cb = [L2+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [L2]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [L2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([L2]::IsIconic($h)) { [L2]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 600 }
    [L2]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    [void](FocusApp $h)
    Start-Sleep -Milliseconds 400
    Click $h 24 88
    Start-Sleep -Milliseconds 1600
    Shot 'C:\px-signup\ld3.png'
    $lines += "hwnd=$h clicked_x"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
