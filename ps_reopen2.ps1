$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\reopen2.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class RO {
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
  $cb = [RO+EnumProc]{
      param($h, $l)
      if (-not [RO]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [RO]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [RO]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [RO]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function Press([int]$x, [int]$y) {
  [RO]::SetCursorPos($x - 40, $y - 25) | Out-Null
  Start-Sleep -Milliseconds 200
  [RO]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 350
  [RO]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 130
  [RO]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 1000
}
try {
    $lines += "hidden=" + (HideConsoles)
    $script:hwnd = [IntPtr]::Zero
    $cb = [RO+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [RO]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [RO]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([RO]::IsIconic($h)) { [RO]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 600 }
    [RO]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    [RO]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 600
    Press 720 120
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\r1.png'
    Press 960 520
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\r2.png'
    Press 1186 222
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\r3.png'
    $lines += "done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
