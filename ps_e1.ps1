$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class E1 {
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
    if ([E1]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [E1]::GetForegroundWindow()
    $p = 0
    $ftid = [E1]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [E1]::GetCurrentThreadId()
    [E1]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [E1]::BringWindowToTop($h) | Out-Null
    [E1]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 150
    [E1]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 300
  }
  return ([E1]::GetForegroundWindow() -eq $h)
}
function Click([IntPtr]$h, [int]$x, [int]$y) {
  [E1]::SetCursorPos($x - 20, $y - 10) | Out-Null
  Start-Sleep -Milliseconds 150
  [E1]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 250
  [void](FocusApp $h)
  [E1]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 70
  [E1]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 700
}
function Key([byte]$vk) {
  [E1]::keybd_event($vk, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 55
  [E1]::keybd_event($vk, 0, 2, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 200
}
$out = 'C:\px-signup\e1.txt'
$lines = @()
try {
    $script:hwnd = [IntPtr]::Zero
    $cb = [E1+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [E1]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [E1]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([E1]::IsIconic($h)) { [E1]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 700 }
    [E1]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    Start-Sleep -Milliseconds 400
    [void](FocusApp $h)
    # A: dirty the month column then confirm
    Click $h 836 504
    Key ([byte]0x28)
    Key ([byte]0x26)
    Click $h 958 607
    Start-Sleep -Milliseconds 1200
    Shot 'C:\px-signup\e1.png'
    # B: tab to the button and press enter
    for ($i = 0; $i -lt 6; $i++) { Key ([byte]0x09) }
    Key ([byte]0x0D)
    Start-Sleep -Milliseconds 1200
    Shot 'C:\px-signup\e2.png'
    # C: click button then space
    Click $h 958 607
    Key ([byte]0x20)
    Start-Sleep -Milliseconds 1200
    Shot 'C:\px-signup\e3.png'
    # D: click outside the modal
    Click $h 958 730
    Start-Sleep -Milliseconds 1200
    Shot 'C:\px-signup\e4.png'
    $lines += "hwnd=$h done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
