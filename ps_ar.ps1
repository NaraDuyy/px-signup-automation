$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class AR {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern void SwitchToThisWindow(IntPtr h, bool alt);
  [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint act, uint p, IntPtr v, uint winini);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, IntPtr extra);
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
  $cb = [AR+EnumProc]{
      param($w, $l)
      if (-not [AR]::IsWindowVisible($w)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [AR]::GetClassName($w, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [AR]::ShowWindow($w, 0) | Out-Null }
      return $true
  }
  [AR]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
}
function Key([byte]$vk, [int]$wait = 400) {
  [AR]::keybd_event($vk, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [AR]::keybd_event($vk, 0, 2, [IntPtr]::Zero)
  Start-Sleep -Milliseconds $wait
}
$out = 'C:\px-signup\ar.txt'
$lines = @()
try {
    [void][AR]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    HideConsoles
    Start-Sleep -Milliseconds 500
    $script:hwnd = [IntPtr]::Zero
    $cb = [AR+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [AR]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [AR]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([AR]::IsIconic($h)) { [AR]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 800 }
    if (-not [AR]::IsZoomed($h)) { [AR]::ShowWindow($h, 3) | Out-Null; Start-Sleep -Milliseconds 1200 }
    for ($i = 0; $i -lt 5; $i++) { if ([AR]::GetForegroundWindow() -eq $h) { break }; [AR]::SwitchToThisWindow($h, $true); Start-Sleep -Milliseconds 300 }
    $lines += "fg=" + ([AR]::GetForegroundWindow() -eq $h)
    for ($i = 0; $i -lt 12; $i++) { Key ([byte]0x28) 420 }
    Start-Sleep -Milliseconds 600
    Shot 'C:\px-signup\ab1.png'
    # try tab to the confirm button then enter
    for ($i = 0; $i -lt 2; $i++) { Key ([byte]0x09) 350 }
    Key ([byte]0x0D) 900
    Shot 'C:\px-signup\ab2.png'
    $lines += "arrows_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
