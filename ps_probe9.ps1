$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\probe9.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class P9 {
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
  $cb = [P9+EnumProc]{
      param($h, $l)
      if (-not [P9]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [P9]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [P9]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [P9]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function Front([IntPtr]$h) {
  if ([P9]::IsIconic($h)) { [P9]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 600 }
  [P9]::ShowWindow($h, 3) | Out-Null
  [P9]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
  $fg = [P9]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [P9]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [P9]::GetCurrentThreadId()
    [P9]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [P9]::BringWindowToTop($h) | Out-Null
    [P9]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 250
    [P9]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 700
}
function Press([int]$x, [int]$y) {
  [P9]::SetCursorPos($x - 40, $y - 25) | Out-Null
  Start-Sleep -Milliseconds 200
  [P9]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 350
  [P9]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 130
  [P9]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 1200
}
try {
    $lines += "hidden=" + (HideConsoles)
    $script:hwnd = [IntPtr]::Zero
    $cb = [P9+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [P9]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [P9]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    Front $h
    Shot 'C:\px-signup\q0.png'
    $lines += "fg0=" + ([P9]::GetForegroundWindow() -eq $h)
    Press 300 620
    $lines += "after_empty fg=" + ([P9]::GetForegroundWindow() -eq $h) + " iconic=" + ([P9]::IsIconic($h))
    Shot 'C:\px-signup\q1.png'
    Front $h
    Press 910 594
    $lines += "after_terms fg=" + ([P9]::GetForegroundWindow() -eq $h) + " iconic=" + ([P9]::IsIconic($h))
    Shot 'C:\px-signup\q2.png'
    Front $h
    Press 960 520
    $lines += "after_signin fg=" + ([P9]::GetForegroundWindow() -eq $h) + " iconic=" + ([P9]::IsIconic($h))
    Shot 'C:\px-signup\q3.png'
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
