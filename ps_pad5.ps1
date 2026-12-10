$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class PD5 {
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
  $cb = [PD5+EnumProc]{
      param($w, $l)
      if (-not [PD5]::IsWindowVisible($w)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [PD5]::GetClassName($w, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [PD5]::ShowWindow($w, 0) | Out-Null }
      return $true
  }
  [PD5]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
}
$out = 'C:\px-signup\pad5.txt'
$lines = @()
try {
    [void][PD5]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    HideConsoles
    Start-Sleep -Milliseconds 600
    $script:hwnd = [IntPtr]::Zero
    $cb = [PD5+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [PD5]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [PD5]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([PD5]::IsIconic($h)) { [PD5]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 900 }
    for ($i = 0; $i -lt 5; $i++) { if ([PD5]::GetForegroundWindow() -eq $h) { break }; [PD5]::SwitchToThisWindow($h, $true); Start-Sleep -Milliseconds 300 }
    $lines += "fg=" + ([PD5]::GetForegroundWindow() -eq $h)
    # walk focus back to the top of the form
    $lines += (python C:\px-signup\vg_cli.py UP UP UP UP UP UP UP UP UP UP)
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\m0.png'
    # Day select is one below Month
    $lines += (python C:\px-signup\vg_cli.py DOWN A)
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\m1.png'
    $lines += "day_open"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
