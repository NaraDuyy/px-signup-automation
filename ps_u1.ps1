$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
. C:\px-signup\padcmd.ps1
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class PDU {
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
$out = 'C:\px-signup\u1.txt'
$lines = @()
try {
    Get-Process cmd -ErrorAction SilentlyContinue | Stop-Process -Force
    [void][PDU]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    $cb = [PDU+EnumProc]{
        param($w, $l)
        if (-not [PDU]::IsWindowVisible($w)) { return $true }
        $sb = New-Object System.Text.StringBuilder 256
        [PDU]::GetClassName($w, $sb, 256) | Out-Null
        $cls = $sb.ToString()
        if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [PDU]::ShowWindow($w, 0) | Out-Null }
        return $true
    }
    [PDU]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $script:hwnd = [IntPtr]::Zero
    $cb2 = [PDU+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [PDU]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [PDU]::EnumWindows($cb2, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([PDU]::IsIconic($h)) { [PDU]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 900 }
    for ($i = 0; $i -lt 6; $i++) { if ([PDU]::GetForegroundWindow() -eq $h) { break }; [PDU]::SwitchToThisWindow($h, $true); Start-Sleep -Milliseconds 400 }
    $lines += "fg=" + ([PDU]::GetForegroundWindow() -eq $h)
    $lines += (Pad UP UP wait0.8)
    Shot 'C:\px-signup\d0.png'
    $lines += "uplift"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
