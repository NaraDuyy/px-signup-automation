$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class MX {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RR r);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern void SwitchToThisWindow(IntPtr h, bool alt);
  [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint act, uint p, IntPtr v, uint winini);
  [StructLayout(LayoutKind.Sequential)] public struct RR { public int L, T, R, B; }
}
"@
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path)
  $g.Dispose(); $b.Dispose()
}
function HideConsoles {
  $cb = [MX+EnumProc]{
      param($w, $l)
      if (-not [MX]::IsWindowVisible($w)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [MX]::GetClassName($w, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [MX]::ShowWindow($w, 0) | Out-Null }
      return $true
  }
  [MX]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
}
$out = 'C:\px-signup\mx.txt'
$lines = @()
try {
    [void][MX]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    HideConsoles
    Start-Sleep -Milliseconds 500
    $script:hwnd = [IntPtr]::Zero
    $cb = [MX+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [MX]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [MX]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    $r = New-Object MX+RR
    [MX]::GetWindowRect($h, [ref]$r) | Out-Null
    $lines += "start rect=$($r.L),$($r.T),$($r.R),$($r.B) zoomed=" + [MX]::IsZoomed($h) + " iconic=" + [MX]::IsIconic($h)
    if ([MX]::IsIconic($h)) { [MX]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 900 }
    if (-not [MX]::IsZoomed($h)) {
        [MX]::ShowWindow($h, 3) | Out-Null
        Start-Sleep -Milliseconds 1200
    }
    $r2 = New-Object MX+RR
    [MX]::GetWindowRect($h, [ref]$r2) | Out-Null
    $lines += "after rect=$($r2.L),$($r2.T),$($r2.R),$($r2.B) zoomed=" + [MX]::IsZoomed($h)
    if (-not [MX]::IsZoomed($h)) {
        [MX]::ShowWindow($h, 9) | Out-Null
        Start-Sleep -Milliseconds 600
        [MX]::ShowWindow($h, 3) | Out-Null
        Start-Sleep -Milliseconds 1000
        $r3 = New-Object MX+RR
        [MX]::GetWindowRect($h, [ref]$r3) | Out-Null
        $lines += "retry rect=$($r3.L),$($r3.T),$($r3.R),$($r3.B) zoomed=" + [MX]::IsZoomed($h)
    }
    [MX]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    for ($i = 0; $i -lt 6; $i++) { if ([MX]::GetForegroundWindow() -eq $h) { break }; [MX]::SwitchToThisWindow($h, $true); Start-Sleep -Milliseconds 300 }
    $lines += "fg_ok=" + ([MX]::GetForegroundWindow() -eq $h) + " hwnd=$h"
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\mx1.png'
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
