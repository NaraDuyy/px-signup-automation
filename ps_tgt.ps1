$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WG {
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
function Focus-App([IntPtr]$h) {
  [WG]::ShowWindow($h, 3) | Out-Null
  [WG]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
  $fg = [WG]::GetForegroundWindow()
  $fpid = 0
  $ftid = [WG]::GetWindowThreadProcessId($fg, [ref]$fpid)
  $mtid = [WG]::GetCurrentThreadId()
  [WG]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
  [WG]::BringWindowToTop($h) | Out-Null
  [WG]::SetForegroundWindow($h) | Out-Null
  Start-Sleep -Milliseconds 250
  [WG]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  Start-Sleep -Milliseconds 500
}
function Click([int]$x, [int]$y) {
  [WG]::SetCursorPos($x - 30, $y - 10) | Out-Null
  Start-Sleep -Milliseconds 200
  [WG]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 450
  [WG]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 130
  [WG]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
$out = 'C:\px-signup\tgt.txt'
$lines = @()
$script:hwnd = [IntPtr]::Zero
$cb = [WG+EnumProc]{
    param($h, $l)
    if (-not [WG]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WG]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[WG]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
Focus-App $h
$lines += "fg_ok=" + ([WG]::GetForegroundWindow() -eq $h)
# 1) calendar icon on the Date row
Click 1188 212
Shot 'C:\px-signup\t1.png'
# 2) submit with empty fields -> expect validation messages
Focus-App $h
Click 962 541
Start-Sleep -Seconds 2
Shot 'C:\px-signup\t2.png'
$lines += "done"
$lines | Out-File $out -Encoding ascii
