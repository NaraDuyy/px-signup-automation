$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\clean.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class CL {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
}
"@
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path)
  $g.Dispose(); $b.Dispose()
}
function Sweep {
  $script:closed = 0
  $pats = @('Software Update', 'WebView2 host', 'ms-gamingoverlay', 'new app to open', 'Task Manager', 'is available!', 'Roblox Signup')
  $cb = [CL+EnumProc]{
      param($h, $l)
      if (-not [CL]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [CL]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [CL]::ShowWindow($h, 0) | Out-Null
          $script:closed++
          return $true
      }
      if ($cls -eq 'Shell_TrayWnd' -or $cls -eq 'Progman' -or $cls -eq 'WorkerW') { return $true }
      $tb = New-Object System.Text.StringBuilder 256
      [CL]::GetWindowText($h, $tb, 256) | Out-Null
      $t = $tb.ToString()
      foreach ($p in $pats) {
          if ($t -like ('*' + $p + '*')) {
              [CL]::PostMessage($h, 0x0010, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null
              $script:closed++
              break
          }
      }
      return $true
  }
  [CL]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:closed
}
function Front([IntPtr]$h) {
  $fg = [CL]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [CL]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [CL]::GetCurrentThreadId()
    [CL]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [CL]::BringWindowToTop($h) | Out-Null
    [CL]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 200
    [CL]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 220
}
function MoveRel([int]$tx, [int]$ty) {
  $cur = New-Object CL+POINT
  [CL]::SetCursorPos(5, 5) | Out-Null
  Start-Sleep -Milliseconds 150
  [CL]::GetCursorPos([ref]$cur) | Out-Null
  $x = $cur.X; $y = $cur.Y
  $guard = 0
  while ((($x - $tx) -ne 0 -or ($y - $ty) -ne 0) -and $guard -lt 200) {
    $dx = [Math]::Max(-25, [Math]::Min(25, $tx - $x))
    $dy = [Math]::Max(-25, [Math]::Min(25, $ty - $y))
    [CL]::mouse_event(0x0001, [uint32]([int]$dx -band 0xFFFF), [uint32]([int]$dy -band 0xFFFF), 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 10
    [CL]::GetCursorPos([ref]$cur) | Out-Null
    $x = $cur.X; $y = $cur.Y
    $guard++
  }
  Start-Sleep -Milliseconds 200
}
function Tap([int]$x, [int]$y) {
  MoveRel $x $y
  [CL]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 130
  [CL]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 700
}
try {
    $lines += "sweep1=" + (Sweep)
    Start-Sleep -Seconds 2
    $lines += "sweep2=" + (Sweep)
    Start-Sleep -Seconds 1
    $script:hwnd = [IntPtr]::Zero
    $cb = [CL+EnumProc]{
        param($h, $l)
        if (-not [CL]::IsWindowVisible($h)) { return $true }
        $sb = New-Object System.Text.StringBuilder 256
        [CL]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [CL]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    $lines += "hwnd=$h"
    [CL]::ShowWindow($h, 3) | Out-Null
    [CL]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    Start-Sleep -Seconds 2
    Front $h
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\k0.png'
    Tap 960 466
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\k1.png'
    Tap 960 214
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\k2.png'
    $lines += "clean_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
