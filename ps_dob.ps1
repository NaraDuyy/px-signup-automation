$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class DB {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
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
  for ($i = 0; $i -lt 10; $i++) {
    if ([DB]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [DB]::GetForegroundWindow()
    $p = 0
    $ftid = [DB]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [DB]::GetCurrentThreadId()
    [DB]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [DB]::BringWindowToTop($h) | Out-Null
    [DB]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 150
    [DB]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 300
  }
  return ([DB]::GetForegroundWindow() -eq $h)
}
function Click([IntPtr]$h, [int]$x, [int]$y) {
  [DB]::SetCursorPos($x - 20, $y - 10) | Out-Null
  Start-Sleep -Milliseconds 140
  [DB]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 220
  [void](FocusApp $h)
  [DB]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 80
  [DB]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 420
}
$out = 'C:\px-signup\dob.txt'
$lines = @()
try {
    $script:hwnd = [IntPtr]::Zero
    $cb = [DB+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [DB]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [DB]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([DB]::IsIconic($h)) { [DB]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 700 }
    [DB]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    Start-Sleep -Milliseconds 400
    [void](FocusApp $h)
    # year down-chevron 10 times: 2021 -> 2011
    for ($i = 1; $i -le 10; $i++) {
        Click $h 1080 546
        if ($i -eq 5) { Shot 'C:\px-signup\y1.png' }
    }
    Start-Sleep -Milliseconds 600
    Shot 'C:\px-signup\y2.png'
    Click $h 958 608
    Start-Sleep -Milliseconds 1200
    Shot 'C:\px-signup\y3.png'
    $lines += "hwnd=$h dob_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
