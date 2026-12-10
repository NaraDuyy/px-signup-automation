$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\rel.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class RL {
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
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, IntPtr extra);
  [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vk);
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
  $fg = [RL]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [RL]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [RL]::GetCurrentThreadId()
    [RL]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [RL]::BringWindowToTop($h) | Out-Null
    [RL]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 180
    [RL]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 250
}
function Click1([int]$x, [int]$y) {
  [RL]::SetCursorPos($x - 25, $y - 12) | Out-Null
  Start-Sleep -Milliseconds 240
  [RL]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 450
  [RL]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 380
  [RL]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 1300
}
$script:hwnd = [IntPtr]::Zero
$cb = [RL+EnumProc]{
    param($h, $l)
    if (-not [RL]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [RL]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[RL]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
Front $h
# release any stuck button state
[RL]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 300
[RL]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 300
$lb = [RL]::GetAsyncKeyState(0x01)
"lbutton_async=$lb" | Out-File $out -Encoding ascii
# keyboard confirm attempt
[RL]::keybd_event(0x0D, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 90
[RL]::keybd_event(0x0D, 0, 2, [IntPtr]::Zero)
Start-Sleep -Seconds 2
Shot 'C:\px-signup\r1.png'
# tap the month row to test whether wheel taps still register
Click1 810 454
Shot 'C:\px-signup\r2.png'
# try confirm again after the tap
Click1 960 608
Start-Sleep -Seconds 2
Shot 'C:\px-signup\r3.png'
"rel done" | Out-File $out -Append -Encoding ascii
