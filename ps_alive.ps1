$out = 'C:\px-signup\alive.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class AV {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsHungAppWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr SendMessageTimeout(IntPtr h, uint msg, IntPtr w, IntPtr l, uint flags, uint timeout, out IntPtr result);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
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
$script:hwnd = [IntPtr]::Zero
$cb = [AV+EnumProc]{
    param($h, $l)
    if (-not [AV]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [AV]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[AV]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
$lines += "hwnd=$h"
$lines += "hung=" + [AV]::IsHungAppWindow($h)
$res = [IntPtr]::Zero
$r1 = [AV]::SendMessageTimeout($h, 0x0000, [IntPtr]::Zero, [IntPtr]::Zero, 0x0002, 3000, [ref]$res)
$lines += "wm_null_ok=$r1"
# bring to front properly
$fg = [AV]::GetForegroundWindow()
$p = 0
$ftid = [AV]::GetWindowThreadProcessId($fg, [ref]$p)
$mtid = [AV]::GetCurrentThreadId()
[AV]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[AV]::BringWindowToTop($h) | Out-Null
$sf = [AV]::SetForegroundWindow($h)
[AV]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 400
$lines += "setfg=$sf fg_now=" + ([AV]::GetForegroundWindow() -eq $h)
# hover: glide across the button and hold still
for ($x = 880; $x -le 1000; $x += 10) { [AV]::SetCursorPos($x, 466) | Out-Null; Start-Sleep -Milliseconds 40 }
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\av1.png'
# click the Sign In button instead, long press
[AV]::SetCursorPos(960, 470) | Out-Null
Start-Sleep -Milliseconds 300
[AV]::SetCursorPos(960, 528) | Out-Null
Start-Sleep -Milliseconds 500
[AV]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 400
[AV]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Seconds 3
Shot 'C:\px-signup\av2.png'
$lines | Out-File $out -Encoding ascii
