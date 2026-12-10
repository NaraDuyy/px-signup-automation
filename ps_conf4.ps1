$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class CF {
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
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, IntPtr extra);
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
    if ([CF]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [CF]::GetForegroundWindow()
    $p = 0
    $ftid = [CF]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [CF]::GetCurrentThreadId()
    [CF]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [CF]::BringWindowToTop($h) | Out-Null
    [CF]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 150
    [CF]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 300
  }
  return ([CF]::GetForegroundWindow() -eq $h)
}
function Click([IntPtr]$h, [int]$x, [int]$y, [int]$n = 1) {
  [CF]::SetCursorPos($x - 20, $y - 10) | Out-Null
  Start-Sleep -Milliseconds 150
  [CF]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 250
  [void](FocusApp $h)
  for ($i = 0; $i -lt $n; $i++) {
    [CF]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 70
    [CF]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 130
  }
  Start-Sleep -Milliseconds 700
}
function Key([byte]$vk) {
  [CF]::keybd_event($vk, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [CF]::keybd_event($vk, 0, 2, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 220
}
$out = 'C:\px-signup\conf4.txt'
$lines = @()
try {
    $script:hwnd = [IntPtr]::Zero
    $cb = [CF+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [CF]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [CF]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([CF]::IsIconic($h)) { [CF]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 700 }
    [CF]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    Start-Sleep -Milliseconds 400
    [void](FocusApp $h)
    Click $h 1080 456 1
    Click $h 958 607 1
    Start-Sleep -Milliseconds 1200
    Shot 'C:\px-signup\d1.png'
    $lines += "after_row_confirm fg=" + ([CF]::GetForegroundWindow() -eq $h)
    Key ([byte]0x28)
    Key ([byte]0x28)
    Key ([byte]0x0D)
    Start-Sleep -Milliseconds 1200
    Shot 'C:\px-signup\d2.png'
    Click $h 718 312 1
    Start-Sleep -Milliseconds 1000
    Shot 'C:\px-signup\d3.png'
    $lines += "hwnd=$h done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
