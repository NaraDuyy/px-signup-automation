$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WK {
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
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, IntPtr extra);
  [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vk);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  public struct POINT { public int X, Y; }
}
"@
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path)
  $g.Dispose(); $b.Dispose()
}
function Key([int]$vk) {
  [WK]::keybd_event([byte]$vk, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 70
  [WK]::keybd_event([byte]$vk, 0, 2, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 250
}
$out = 'C:\px-signup\keys.txt'
$lines = @()
$script:hwnd = [IntPtr]::Zero
$cb = [WK+EnumProc]{
    param($h, $l)
    if (-not [WK]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WK]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[WK]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
[WK]::ShowWindow($h, 3) | Out-Null
[WK]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
$fg = [WK]::GetForegroundWindow()
$fpid = 0
$ftid = [WK]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WK]::GetCurrentThreadId()
[WK]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WK]::BringWindowToTop($h) | Out-Null
[WK]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 250
[WK]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 800
$pt = New-Object WK+POINT
[WK]::GetCursorPos([ref]$pt) | Out-Null
$lines += "cursor=" + $pt.X + "," + $pt.Y + " fg_ok=" + ([WK]::GetForegroundWindow() -eq $h)
Shot 'C:\px-signup\k0.png'
Key 9
Shot 'C:\px-signup\k1.png'
Key 9
Shot 'C:\px-signup\k2.png'
Key 13
Start-Sleep -Seconds 4
Shot 'C:\px-signup\k3.png'
$lines += "keys_sent=tab,tab,enter"
$lines | Out-File $out -Encoding ascii
