$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\cap.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class CP {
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
  [DllImport("user32.dll")] public static extern IntPtr GetCapture();
  [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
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
  $cb = [CP+EnumProc]{
      param($h, $l)
      if (-not [CP]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [CP]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [CP]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [CP]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function FocusApp([IntPtr]$h) {
  for ($i = 0; $i -lt 6; $i++) {
    if ([CP]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [CP]::GetForegroundWindow()
    $p = 0
    $ftid = [CP]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [CP]::GetCurrentThreadId()
    [CP]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [CP]::BringWindowToTop($h) | Out-Null
    [CP]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 120
    [CP]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 250
  }
  return ([CP]::GetForegroundWindow() -eq $h)
}
function Click([IntPtr]$h, [int]$x, [int]$y) {
  [CP]::SetCursorPos($x - 30, $y - 15) | Out-Null
  Start-Sleep -Milliseconds 170
  [CP]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 260
  [void](FocusApp $h)
  [CP]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 100
  [CP]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 800
}
function DragYear([IntPtr]$h) {
  [void](FocusApp $h)
  [CP]::SetCursorPos(1092, 470) | Out-Null
  Start-Sleep -Milliseconds 220
  [CP]::SetCursorPos(1092, 498) | Out-Null
  Start-Sleep -Milliseconds 320
  [CP]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 380
  for ($y = 498; $y -le 558; $y += 6) {
    [CP]::SetCursorPos(1092, $y) | Out-Null
    Start-Sleep -Milliseconds 35
  }
  Start-Sleep -Milliseconds 150
  [CP]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 1100
}
function FindApp {
  $script:hwnd = [IntPtr]::Zero
  $cb = [CP+EnumProc]{
      param($h, $l)
      $sb = New-Object System.Text.StringBuilder 256
      [CP]::GetClassName($h, $sb, 256) | Out-Null
      if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
      return $true
  }
  [CP]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:hwnd
}
try {
    Start-Sleep -Milliseconds 1500
    HideConsoles | Out-Null
    $h = FindApp
    $lines += "hwnd=" + $h
    if ([CP]::IsIconic($h)) { [CP]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 600 }
    [CP]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    [void](FocusApp $h)
    Start-Sleep -Milliseconds 500
    Click $h 960 520
    Start-Sleep -Milliseconds 1500
    Shot 'C:\px-signup\cp1.png'
    Click $h 1186 222
    Start-Sleep -Milliseconds 1800
    Shot 'C:\px-signup\cp2.png'
    DragYear $h
    Shot 'C:\px-signup\cp3.png'
    # capture state after the first gesture
    $cap = [CP]::GetCapture()
    $lines += "capture_after_drag=" + $cap
    # blow away capture/focus: minimise, click desktop, restore
    [CP]::ShowWindow($h, 6) | Out-Null
    Start-Sleep -Milliseconds 900
    [CP]::SetCursorPos(900, 700) | Out-Null
    Start-Sleep -Milliseconds 250
    [CP]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 120
    [CP]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 500
    [CP]::ShowWindow($h, 9) | Out-Null
    Start-Sleep -Milliseconds 900
    [CP]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    [void](FocusApp $h)
    Start-Sleep -Milliseconds 700
    $lines += "capture_after_restore=" + ([CP]::GetCapture())
    Shot 'C:\px-signup\cp4.png'
    DragYear $h
    Shot 'C:\px-signup\cp5.png'
    $lines += "cap_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
