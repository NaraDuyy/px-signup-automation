$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\sweep2.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class S2 {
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
  $cb = [S2+EnumProc]{
      param($h, $l)
      if (-not [S2]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [S2]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [S2]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [S2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function Restore([IntPtr]$h) {
  if ([S2]::IsIconic($h)) { [S2]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 500 }
  [S2]::ShowWindow($h, 5) | Out-Null
  [S2]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
  $fg = [S2]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [S2]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [S2]::GetCurrentThreadId()
    [S2]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [S2]::BringWindowToTop($h) | Out-Null
    [S2]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 200
    [S2]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 400
}
function MoveRel([int]$tx, [int]$ty) {
  $cur = New-Object S2+POINT
  [S2]::SetCursorPos(5, 5) | Out-Null
  Start-Sleep -Milliseconds 150
  [S2]::GetCursorPos([ref]$cur) | Out-Null
  $x = $cur.X; $y = $cur.Y
  $guard = 0
  while ((($x - $tx) -ne 0 -or ($y - $ty) -ne 0) -and $guard -lt 200) {
    $dx = [Math]::Max(-25, [Math]::Min(25, $tx - $x))
    $dy = [Math]::Max(-25, [Math]::Min(25, $ty - $y))
    [S2]::mouse_event(0x0001, [uint32]([int]$dx -band 0xFFFF), [uint32]([int]$dy -band 0xFFFF), 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 10
    [S2]::GetCursorPos([ref]$cur) | Out-Null
    $x = $cur.X; $y = $cur.Y
    $guard++
  }
  Start-Sleep -Milliseconds 220
}
function Press([int]$x, [int]$y) {
  MoveRel $x $y
  [S2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 200
  [S2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 1600
}
try {
    $lines += "hidden=" + (HideConsoles)
    $script:hwnd = [IntPtr]::Zero
    $cb = [S2+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [S2]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [S2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    Restore $h
    Shot 'C:\px-signup\w0b.png'
    Press 960 446
    Shot 'C:\px-signup\w1b.png'
    Press 960 456
    Shot 'C:\px-signup\w2b.png'
    Press 960 466
    Shot 'C:\px-signup\w3b.png'
    $lines += "sweep2_done iconic=" + ([S2]::IsIconic($h))
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
