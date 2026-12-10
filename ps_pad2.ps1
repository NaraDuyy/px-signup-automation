$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class PD2 {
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
function HideConsoles {
  $cb = [PD2+EnumProc]{
      param($w, $l)
      if (-not [PD2]::IsWindowVisible($w)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [PD2]::GetClassName($w, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [PD2]::ShowWindow($w, 0) | Out-Null }
      return $true
  }
  [PD2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
}
$out = 'C:\px-signup\pad2.txt'
$lines = @()
try {
    [void][PD2]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    HideConsoles
    Start-Sleep -Milliseconds 600
    $script:hwnd = [IntPtr]::Zero
    $cb = [PD2+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [PD2]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [PD2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([PD2]::IsIconic($h)) { [PD2]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 900 }
    for ($i = 0; $i -lt 5; $i++) { if ([PD2]::GetForegroundWindow() -eq $h) { break }; [PD2]::SwitchToThisWindow($h, $true); Start-Sleep -Milliseconds 300 }
    $lines += "fg=" + ([PD2]::GetForegroundWindow() -eq $h)
    Shot 'C:\px-signup\f0.png'
    $lines += (python C:\px-signup\vg_cli.py RIGHT)
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\f1.png'
    $lines += (python C:\px-signup\vg_cli.py DOWN)
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\f2.png'
    $lines += (python C:\px-signup\vg_cli.py A)
    Start-Sleep -Milliseconds 1000
    Shot 'C:\px-signup\f3.png'
    $lines += (python C:\px-signup\vg_cli.py DOWN DOWN)
    Start-Sleep -Milliseconds 1000
    Shot 'C:\px-signup\f4.png'
    $lines += "nav_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
