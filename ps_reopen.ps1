$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WR {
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
function Click([int]$x, [int]$y) {
  [WR]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 400
  [WR]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 120
  [WR]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 800
}
$script:hwnd = [IntPtr]::Zero
$cb = [WR+EnumProc]{
    param($h, $l)
    if (-not [WR]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WR]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[WR]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
[WR]::ShowWindow($h, 3) | Out-Null
[WR]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
$fg = [WR]::GetForegroundWindow()
$fpid = 0
$ftid = [WR]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WR]::GetCurrentThreadId()
[WR]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WR]::BringWindowToTop($h) | Out-Null
[WR]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 300
[WR]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 800
# close the modal with the circled X in its header
Click 1200 120
Start-Sleep -Seconds 2
Shot 'C:\px-signup\r0.png'
# reopen from the landing button
Click 962 464
Start-Sleep -Seconds 3
Shot 'C:\px-signup\r1.png'
"reopen_done" | Out-File 'C:\px-signup\r.txt' -Encoding ascii
