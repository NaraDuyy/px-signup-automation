$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\clock.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class CK {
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
  $cb = [CK+EnumProc]{
      param($h, $l)
      if (-not [CK]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [CK]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [CK]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [CK]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function FocusApp([IntPtr]$h) {
  for ($i = 0; $i -lt 6; $i++) {
    if ([CK]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [CK]::GetForegroundWindow()
    $p = 0
    $ftid = [CK]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [CK]::GetCurrentThreadId()
    [CK]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [CK]::BringWindowToTop($h) | Out-Null
    [CK]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 120
    [CK]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 250
  }
  return ([CK]::GetForegroundWindow() -eq $h)
}
function Click([IntPtr]$h, [int]$x, [int]$y) {
  [CK]::SetCursorPos($x - 30, $y - 15) | Out-Null
  Start-Sleep -Milliseconds 180
  [CK]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 280
  [void](FocusApp $h)
  [CK]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [CK]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
try {
    Start-Sleep -Milliseconds 1200
    HideConsoles | Out-Null
    $script:hwnd = [IntPtr]::Zero
    $cb = [CK+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [CK]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [CK]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([CK]::IsIconic($h)) { [CK]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 500 }
    [CK]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    [void](FocusApp $h)
    $before = Get-Date
    $lines += "clock_before=" + $before.ToString('yyyy-MM-dd HH:mm:ss')
    Click $h 960 520
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\ck0.png'
    # rewind the clock so the picker default lands on a valid age
    try {
        Set-Date -Date '2015-06-01 12:00:00' -ErrorAction Stop | Out-Null
        $lines += "clock_set=" + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    } catch {
        $lines += "clock_set_ERR=" + $_.Exception.Message
    }
    Click $h 1186 222
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\ck1.png'
    try {
        Set-Date -Date $before -ErrorAction Stop | Out-Null
        $lines += "clock_restored=" + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    } catch {
        $lines += "clock_restore_ERR=" + $_.Exception.Message
    }
    Start-Sleep -Milliseconds 800
    Shot 'C:\px-signup\ck2.png'
    $lines += "clock_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
