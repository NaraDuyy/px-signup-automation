$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class KY {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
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
  $cb = [KY+EnumProc]{
      param($w, $l)
      if (-not [KY]::IsWindowVisible($w)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [KY]::GetClassName($w, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [KY]::ShowWindow($w, 0) | Out-Null }
      return $true
  }
  [KY]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
}
$out = 'C:\px-signup\ky.txt'
$lines = @()
try {
    [void][KY]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    HideConsoles
    Start-Sleep -Milliseconds 500
    $script:hwnd = [IntPtr]::Zero
    $cb = [KY+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [KY]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [KY]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([KY]::IsIconic($h)) { [KY]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 800 }
    for ($i = 0; $i -lt 5; $i++) { if ([KY]::GetForegroundWindow() -eq $h) { break }; [KY]::SwitchToThisWindow($h, $true); Start-Sleep -Milliseconds 300 }
    $lines += "fg=" + ([KY]::GetForegroundWindow() -eq $h)
    [KY]::keybd_event(0x0D, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 60; [KY]::keybd_event(0x0D, 0, 2, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\y1a.png'
    [KY]::keybd_event(0x20, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 60; [KY]::keybd_event(0x20, 0, 2, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\y2a.png'
    for ($i = 0; $i -lt 3; $i++) { [KY]::keybd_event(0x09, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 60; [KY]::keybd_event(0x09, 0, 2, [IntPtr]::Zero); Start-Sleep -Milliseconds 300 }
    [KY]::keybd_event(0x0D, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 60; [KY]::keybd_event(0x0D, 0, 2, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 1000
    Shot 'C:\px-signup\y3a.png'
    $lines += "keys_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
