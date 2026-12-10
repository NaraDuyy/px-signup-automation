$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
. C:\px-signup\padcmd.ps1
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class PDY {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern void SwitchToThisWindow(IntPtr h, bool alt);
  [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint act, uint p, IntPtr v, uint winini);
}
"@
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path)
  $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\y1.txt'
$lines = @()
try {
    Get-Process cmd, conhost -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -eq 'cmd' } | Stop-Process -Force
    [void][PDY]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    $cb = [PDY+EnumProc]{
        param($w, $l)
        if (-not [PDY]::IsWindowVisible($w)) { return $true }
        $sb = New-Object System.Text.StringBuilder 256
        [PDY]::GetClassName($w, $sb, 256) | Out-Null
        $cls = $sb.ToString()
        if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [PDY]::ShowWindow($w, 0) | Out-Null }
        return $true
    }
    [PDY]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $script:hwnd = [IntPtr]::Zero
    $cb2 = [PDY+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [PDY]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [PDY]::EnumWindows($cb2, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([PDY]::IsIconic($h)) { [PDY]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 900 }
    for ($i = 0; $i -lt 6; $i++) { if ([PDY]::GetForegroundWindow() -eq $h) { break }; [PDY]::SwitchToThisWindow($h, $true); Start-Sleep -Milliseconds 400 }
    $lines += "fg=" + ([PDY]::GetForegroundWindow() -eq $h)
    # close whatever list is open, reopen the year list from the focused select
    $lines += (Pad B)
    Start-Sleep -Milliseconds 800
    Shot 'C:\px-signup\y0.png'
    $lines += (Pad A wait0.9)
    Shot 'C:\px-signup\y1a.png'
    $lines += (Pad DOWN16 wait1.0)
    Shot 'C:\px-signup\y1b.png'
    $lines += "year_scrolled"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
