$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class CL2 {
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
$lines = @()
try {
    Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 3
    [void][CL2]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    $cb = [CL2+EnumProc]{
        param($w, $l)
        if (-not [CL2]::IsWindowVisible($w)) { return $true }
        $sb = New-Object System.Text.StringBuilder 256
        [CL2]::GetClassName($w, $sb, 256) | Out-Null
        $cls = $sb.ToString()
        if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [CL2]::ShowWindow($w, 0) | Out-Null }
        return $true
    }
    [CL2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $script:hwnd = [IntPtr]::Zero
    $cb2 = [CL2+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [CL2]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [CL2]::EnumWindows($cb2, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([CL2]::IsIconic($h)) { [CL2]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 900 }
    for ($i = 0; $i -lt 6; $i++) { if ([CL2]::GetForegroundWindow() -eq $h) { break }; [CL2]::SwitchToThisWindow($h, $true); Start-Sleep -Milliseconds 400 }
    $lines += "fg=" + ([CL2]::GetForegroundWindow() -eq $h) + " hwnd=$h"
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\k1.png'
    $lines += "closed_edge"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File 'C:\px-signup\cl2.txt' -Encoding ascii
