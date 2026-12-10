$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\click2.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class C2 {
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
function HideConsoles {
  $script:hid = 0
  $cb = [C2+EnumProc]{
      param($h, $l)
      if (-not [C2]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [C2]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [C2]::ShowWindow($h, 0) | Out-Null
          $script:hid++
      }
      return $true
  }
  [C2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:hid
}
function CloseHost {
  $script:closed = 0
  $cb = [C2+EnumProc]{
      param($h, $l)
      if (-not [C2]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [C2]::GetClassName($h, $sb, 256) | Out-Null
      if ($sb.ToString() -eq 'WINDOWSCLIENT') { return $true }
      $tb = New-Object System.Text.StringBuilder 256
      [C2]::GetWindowText($h, $tb, 256) | Out-Null
      if ($tb.ToString() -like '*WebView2 host*') {
          [C2]::PostMessage($h, 0x0010, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null
          $script:closed++
      }
      return $true
  }
  [C2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:closed
}
function Front([IntPtr]$h) {
  $fg = [C2]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [C2]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [C2]::GetCurrentThreadId()
    [C2]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [C2]::BringWindowToTop($h) | Out-Null
    [C2]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 200
    [C2]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 220
}
function MoveRel([int]$tx, [int]$ty) {
  $cur = New-Object C2+POINT
  [C2]::SetCursorPos(5, 5) | Out-Null
  Start-Sleep -Milliseconds 150
  [C2]::GetCursorPos([ref]$cur) | Out-Null
  $x = $cur.X; $y = $cur.Y
  $guard = 0
  while ((($x - $tx) -ne 0 -or ($y - $ty) -ne 0) -and $guard -lt 200) {
    $dx = [Math]::Max(-25, [Math]::Min(25, $tx - $x))
    $dy = [Math]::Max(-25, [Math]::Min(25, $ty - $y))
    [C2]::mouse_event(0x0001, [uint32]([int]$dx -band 0xFFFF), [uint32]([int]$dy -band 0xFFFF), 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 10
    [C2]::GetCursorPos([ref]$cur) | Out-Null
    $x = $cur.X; $y = $cur.Y
    $guard++
  }
  Start-Sleep -Milliseconds 200
}
function Tap([int]$x, [int]$y) {
  MoveRel $x $y
  [C2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 130
  [C2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 800
}
try {
    $lines += "hidden=" + (HideConsoles)
    $lines += "host_closed=" + (CloseHost)
    Start-Sleep -Milliseconds 800
    $script:hwnd = [IntPtr]::Zero
    $cb = [C2+EnumProc]{
        param($h, $l)
        if (-not [C2]::IsWindowVisible($h)) { return $true }
        $sb = New-Object System.Text.StringBuilder 256
        [C2]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [C2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    Front $h
    Start-Sleep -Milliseconds 600
    Tap 960 466
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\n1.png'
    Tap 960 466
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\n2.png'
    $lines += "click2_done hwnd=$h"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
