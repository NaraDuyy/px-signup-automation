$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\scroll.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class SC {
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
  for ($i = 0; $i -lt 6; $i++) {
    if ([SC]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [SC]::GetForegroundWindow()
    $p = 0
    $ftid = [SC]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [SC]::GetCurrentThreadId()
    [SC]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [SC]::BringWindowToTop($h) | Out-Null
    [SC]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 120
    [SC]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 250
  }
  return ([SC]::GetForegroundWindow() -eq $h)
}
try {
    $script:hwnd = [IntPtr]::Zero
    $cb = [SC+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [SC]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [SC]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([SC]::IsIconic($h)) { [SC]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 600 }
    [SC]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    [void](FocusApp $h)
    Start-Sleep -Milliseconds 500
    [SC]::SetCursorPos(960, 420) | Out-Null
    Start-Sleep -Milliseconds 300
    for ($i = 0; $i -lt 5; $i++) {
        [SC]::mouse_event(0x0800, 0, 0, 4294967176, [IntPtr]::Zero)
        Start-Sleep -Milliseconds 180
    }
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\sc1.png'
    for ($i = 0; $i -lt 8; $i++) {
        [SC]::mouse_event(0x0800, 0, 0, 120, [IntPtr]::Zero)
        Start-Sleep -Milliseconds 180
    }
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\sc2.png'
    $lines += "hwnd=$h scrolled"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
