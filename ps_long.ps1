$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\long.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class LG {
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
  $cb = [LG+EnumProc]{
      param($h, $l)
      if (-not [LG]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [LG]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [LG]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [LG]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function FocusApp([IntPtr]$h) {
  for ($i = 0; $i -lt 5; $i++) {
    if ([LG]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [LG]::GetForegroundWindow()
    $p = 0
    $ftid = [LG]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [LG]::GetCurrentThreadId()
    [LG]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [LG]::BringWindowToTop($h) | Out-Null
    [LG]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 120
    [LG]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 200
  }
  return ([LG]::GetForegroundWindow() -eq $h)
}
function Click([int]$x, [int]$y) {
  [LG]::SetCursorPos($x - 30, $y - 15) | Out-Null
  Start-Sleep -Milliseconds 180
  [LG]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 260
  [LG]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 100
  [LG]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 700
}
try {
    Start-Sleep -Milliseconds 1500
    HideConsoles | Out-Null
    $script:hwnd = [IntPtr]::Zero
    $cb = [LG+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [LG]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [LG]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([LG]::IsIconic($h)) { [LG]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 500 }
    [LG]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    [void](FocusApp $h)
    # dismiss picker by clicking outside it (still inside the app)
    Click 300 900
    Start-Sleep -Milliseconds 800
    Shot 'C:\px-signup\l0.png'
    # reopen: calendar icon
    [void](FocusApp $h)
    Click 1186 222
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\l1.png'
    # one long drag on the year column
    [void](FocusApp $h)
    [LG]::SetCursorPos(1092, 470) | Out-Null
    Start-Sleep -Milliseconds 250
    [LG]::SetCursorPos(1092, 498) | Out-Null
    Start-Sleep -Milliseconds 350
    [LG]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 400
    for ($y = 498; $y -le 980; $y += 8) {
        [LG]::SetCursorPos(1092, $y) | Out-Null
        Start-Sleep -Milliseconds 25
    }
    Start-Sleep -Milliseconds 200
    [LG]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 1500
    Shot 'C:\px-signup\l2.png'
    $lines += "long_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
