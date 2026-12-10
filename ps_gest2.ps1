$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\gest2.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class G2 {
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
  $cb = [G2+EnumProc]{
      param($h, $l)
      if (-not [G2]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [G2]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [G2]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [G2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function FocusApp([IntPtr]$h) {
  for ($i = 0; $i -lt 5; $i++) {
    if ([G2]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [G2]::GetForegroundWindow()
    $p = 0
    $ftid = [G2]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [G2]::GetCurrentThreadId()
    [G2]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [G2]::BringWindowToTop($h) | Out-Null
    [G2]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 120
    [G2]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 200
  }
  return ([G2]::GetForegroundWindow() -eq $h)
}
function Click([int]$x, [int]$y) {
  [G2]::SetCursorPos($x - 30, $y - 15) | Out-Null
  Start-Sleep -Milliseconds 180
  [G2]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 260
  [G2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 100
  [G2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 500
}
function DragYear {
  [G2]::SetCursorPos(1092, 470) | Out-Null
  Start-Sleep -Milliseconds 200
  [G2]::SetCursorPos(1092, 498) | Out-Null
  Start-Sleep -Milliseconds 300
  [G2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 400
  for ($y = 498; $y -le 558; $y += 6) {
    [G2]::SetCursorPos(1092, $y) | Out-Null
    Start-Sleep -Milliseconds 35
  }
  Start-Sleep -Milliseconds 150
  [G2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 1000
}
try {
    Start-Sleep -Milliseconds 1500
    HideConsoles | Out-Null
    $script:hwnd = [IntPtr]::Zero
    $cb = [G2+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [G2]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [G2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([G2]::IsIconic($h)) { [G2]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 500 }
    [G2]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    [void](FocusApp $h)
    for ($n = 1; $n -le 3; $n++) {
        Click 960 312
        [void](FocusApp $h)
        DragYear
    }
    Shot 'C:\px-signup\g21.png'
    $lines += "gest2_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
