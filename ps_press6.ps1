$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\press6.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class C6 {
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
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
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
  $script:n = 0
  $cb = [C6+EnumProc]{
      param($h, $l)
      if (-not [C6]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [C6]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [C6]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [C6]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function Front([IntPtr]$h) {
  if ([C6]::IsIconic($h)) { [C6]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 300 }
  [C6]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
  $fg = [C6]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [C6]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [C6]::GetCurrentThreadId()
    [C6]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [C6]::BringWindowToTop($h) | Out-Null
    [C6]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 200
    [C6]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 250
}
function MoveRel([int]$tx, [int]$ty) {
  $cur = New-Object C6+POINT
  [C6]::SetCursorPos(5, 5) | Out-Null
  Start-Sleep -Milliseconds 150
  [C6]::GetCursorPos([ref]$cur) | Out-Null
  $x = $cur.X; $y = $cur.Y
  $guard = 0
  while ((($x - $tx) -ne 0 -or ($y - $ty) -ne 0) -and $guard -lt 200) {
    $dx = [Math]::Max(-25, [Math]::Min(25, $tx - $x))
    $dy = [Math]::Max(-25, [Math]::Min(25, $ty - $y))
    [C6]::mouse_event(0x0001, [uint32]([int]$dx -band 0xFFFF), [uint32]([int]$dy -band 0xFFFF), 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 10
    [C6]::GetCursorPos([ref]$cur) | Out-Null
    $x = $cur.X; $y = $cur.Y
    $guard++
  }
  Start-Sleep -Milliseconds 220
}
function Press([int]$x, [int]$y) {
  MoveRel $x $y
  [C6]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 390
  [C6]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
try {
    $lines += "hidden=" + (HideConsoles)
    $script:hwnd = [IntPtr]::Zero
    $cb = [C6+EnumProc]{
        param($h, $l)
        if (-not [C6]::IsWindowVisible($h)) { return $true }
        $sb = New-Object System.Text.StringBuilder 256
        [C6]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [C6]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    Front $h
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\v0.png'
    Press 960 6
    Start-Sleep -Milliseconds 800
    Press 960 466
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\v1.png'
    Press 960 466
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\v2.png'
    $lines += "press6_done hwnd=$h iconic=" + ([C6]::IsIconic($h))
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
