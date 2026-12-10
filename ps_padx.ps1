$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
. C:\px-signup\padcmd.ps1
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class PDX {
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
$out = 'C:\px-signup\padx.txt'
$lines = @()
try {
    Get-Process cmd -ErrorAction SilentlyContinue | Stop-Process -Force
    Get-Process conhost -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 1
    [void][PDX]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    $cb = [PDX+EnumProc]{
        param($w, $l)
        if (-not [PDX]::IsWindowVisible($w)) { return $true }
        $sb = New-Object System.Text.StringBuilder 256
        [PDX]::GetClassName($w, $sb, 256) | Out-Null
        $cls = $sb.ToString()
        if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [PDX]::ShowWindow($w, 0) | Out-Null }
        return $true
    }
    [PDX]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $script:hwnd = [IntPtr]::Zero
    $cb2 = [PDX+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [PDX]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [PDX]::EnumWindows($cb2, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([PDX]::IsIconic($h)) { [PDX]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 900 }
    for ($i = 0; $i -lt 6; $i++) { if ([PDX]::GetForegroundWindow() -eq $h) { break }; [PDX]::SwitchToThisWindow($h, $true); Start-Sleep -Milliseconds 400 }
    Start-Sleep -Milliseconds 700
    $lines += "fg=" + ([PDX]::GetForegroundWindow() -eq $h)
    Shot 'C:\px-signup\t1.png'
    $lines += "clean_shot"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
