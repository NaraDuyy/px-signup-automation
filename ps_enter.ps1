$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WN {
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
function Key([int]$vk) {
  [WN]::keybd_event([byte]$vk, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 80
  [WN]::keybd_event([byte]$vk, 0, 2, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 500
}
$out = 'C:\px-signup\ent.txt'
$lines = @()
$script:hwnd = [IntPtr]::Zero
$cb = [WN+EnumProc]{
    param($h, $l)
    if (-not [WN]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WN]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[WN]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
[WN]::ShowWindow($h, 3) | Out-Null
[WN]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
$fg = [WN]::GetForegroundWindow()
$fpid = 0
$ftid = [WN]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WN]::GetCurrentThreadId()
[WN]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WN]::BringWindowToTop($h) | Out-Null
[WN]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 300
[WN]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 800
$lines += "fg_ok=" + ([WN]::GetForegroundWindow() -eq $h)
Key 13
Start-Sleep -Seconds 2
Shot 'C:\px-signup\e1.png'
Key 40
Key 40
Key 13
Start-Sleep -Seconds 2
Shot 'C:\px-signup\e2.png'
$lines += "sent enter,down,down,enter"
$lines | Out-File $out -Encoding ascii
