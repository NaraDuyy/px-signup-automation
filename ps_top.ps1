$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WT {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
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
$out = 'C:\px-signup\top.txt'
$lines = @()
$script:hwnd = [IntPtr]::Zero
$cb = [WT+EnumProc]{
    param($h, $l)
    if (-not [WT]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WT]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[WT]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
$lines += "hwnd=" + $h
if ($h -eq [IntPtr]::Zero) { $lines += "no window"; $lines | Out-File $out -Encoding ascii; exit }
[WT]::ShowWindow($h, 9) | Out-Null
[WT]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
Start-Sleep -Milliseconds 400
$fg = [WT]::GetForegroundWindow()
$fpid = 0
$ftid = [WT]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WT]::GetCurrentThreadId()
[WT]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WT]::BringWindowToTop($h) | Out-Null
[WT]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 300
[WT]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\p_top.png'
$lines += "fg_ok=" + ([WT]::GetForegroundWindow() -eq $h)
$lines | Out-File $out -Encoding ascii
