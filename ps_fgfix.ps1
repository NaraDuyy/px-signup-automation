$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\fgfix.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class FF {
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
  $cb = [FF+EnumProc]{
      param($h, $l)
      if (-not [FF]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [FF]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [FF]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [FF]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function FocusApp([IntPtr]$h) {
  for ($i = 0; $i -lt 8; $i++) {
    if ([FF]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [FF]::GetForegroundWindow()
    $p = 0
    $ftid = [FF]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [FF]::GetCurrentThreadId()
    [FF]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [FF]::BringWindowToTop($h) | Out-Null
    [FF]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 120
    [FF]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 250
  }
  return ([FF]::GetForegroundWindow() -eq $h)
}
function Press([IntPtr]$h, [int]$x, [int]$y) {
  [FF]::SetCursorPos($x - 40, $y - 25) | Out-Null
  Start-Sleep -Milliseconds 150
  [FF]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 300
  $f = FocusApp $h
  [FF]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [FF]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 800
  return $f
}
try {
    Start-Sleep -Milliseconds 1800
    $lines += "hidden1=" + (HideConsoles)
    Start-Sleep -Milliseconds 900
    $lines += "hidden2=" + (HideConsoles)
    $script:hwnd = [IntPtr]::Zero
    $cb = [FF+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [FF]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [FF]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([FF]::IsIconic($h)) { [FF]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 600 }
    [FF]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    $ok = FocusApp $h
    $lines += "focus0=$ok"
    Shot 'C:\px-signup\z0.png'
    $r = Press $h 960 608
    $lines += "confirm_focus=$r fg_ok=" + ([FF]::GetForegroundWindow() -eq $h)
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\z1.png'
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
