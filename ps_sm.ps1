$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class SM {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RR r);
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
  $cb = [SM+EnumProc]{
      param($w, $l)
      if (-not [SM]::IsWindowVisible($w)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [SM]::GetClassName($w, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [SM]::ShowWindow($w, 0) | Out-Null }
      return $true
  }
  [SM]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
}
$out = 'C:\px-signup\sm.txt'
$lines = @()
try {
    [void][SM]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    HideConsoles
    Start-Sleep -Milliseconds 600
    $script:hwnd = [IntPtr]::Zero
    $cb = [SM+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [SM]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [SM]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([SM]::IsZoomed($h)) { [SM]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 900 }
    [SM]::SetWindowPos($h, [IntPtr](0), 60, 60, 1280, 860, 0x0040) | Out-Null
    Start-Sleep -Milliseconds 1200
    $r = New-Object SM+RR
    [SM]::GetWindowRect($h, [ref]$r) | Out-Null
    $lines += "rect=$($r.L),$($r.T),$($r.R),$($r.B) zoom=" + [SM]::IsZoomed($h)
    for ($i = 0; $i -lt 5; $i++) { if ([SM]::GetForegroundWindow() -eq $h) { break }; [SM]::SwitchToThisWindow($h, $true); Start-Sleep -Milliseconds 300 }
    Start-Sleep -Milliseconds 1500
    Shot 'C:\px-signup\sm1.png'
    $lines += "resized"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
