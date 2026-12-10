$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\land.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class LD {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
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
  $script:n = 0
  $cb = [LD+EnumProc]{
      param($h, $l)
      if (-not [LD]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [LD]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [LD]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [LD]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function FocusApp([IntPtr]$h) {
  for ($i = 0; $i -lt 6; $i++) {
    if ([LD]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [LD]::GetForegroundWindow()
    $p = 0
    $ftid = [LD]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [LD]::GetCurrentThreadId()
    [LD]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [LD]::BringWindowToTop($h) | Out-Null
    [LD]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 120
    [LD]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 250
  }
  return ([LD]::GetForegroundWindow() -eq $h)
}
function Click([IntPtr]$h, [int]$x, [int]$y) {
  [LD]::SetCursorPos($x - 30, $y - 15) | Out-Null
  Start-Sleep -Milliseconds 170
  [LD]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 260
  [void](FocusApp $h)
  [LD]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 100
  [LD]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 800
}
try {
    Start-Sleep -Milliseconds 1500
    HideConsoles | Out-Null
    $script:hwnd = [IntPtr]::Zero
    $cb = [LD+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [LD]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [LD]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([LD]::IsIconic($h)) { [LD]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 600 }
    [LD]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    [void](FocusApp $h)
    Start-Sleep -Milliseconds 400
    Click $h 44 88
    Start-Sleep -Milliseconds 1500
    Shot 'C:\px-signup\ld1.png'
    Click $h 960 466
    Start-Sleep -Milliseconds 1800
    Shot 'C:\px-signup\ld2.png'
    $lines += "hwnd=$h land_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
