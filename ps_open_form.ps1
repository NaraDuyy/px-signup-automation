$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\open_form.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class OF {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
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
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT2 r);
  [StructLayout(LayoutKind.Sequential)] public struct RECT2 { public int L, T, R, B; }
}
"@
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path)
  $g.Dispose(); $b.Dispose()
}
function FocusApp([IntPtr]$h) {
  for ($i = 0; $i -lt 8; $i++) {
    if ([OF]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [OF]::GetForegroundWindow()
    $p = 0
    $ftid = [OF]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [OF]::GetCurrentThreadId()
    [OF]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [OF]::BringWindowToTop($h) | Out-Null
    [OF]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 150
    [OF]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 250
  }
  return ([OF]::GetForegroundWindow() -eq $h)
}
function HideConsoles {
  $script:n = 0
  $cb = [OF+EnumProc]{
      param($h, $l)
      $sb = New-Object System.Text.StringBuilder 256
      [OF]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') {
          [OF]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [OF]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function Click([IntPtr]$h, [int]$x, [int]$y) {
  [OF]::SetCursorPos($x - 25, $y - 12) | Out-Null
  Start-Sleep -Milliseconds 180
  [OF]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 300
  $f = FocusApp $h
  [OF]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [OF]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
  return $f
}
try {
    Start-Sleep -Milliseconds 1200
    $lines += "hidden=" + (HideConsoles)
    $script:hwnd = [IntPtr]::Zero
    $cb = [OF+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [OF]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [OF]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([OF]::IsIconic($h)) { [OF]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 700 }
    [OF]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    Start-Sleep -Milliseconds 500
    $r = New-Object OF+RECT2
    [OF]::GetWindowRect($h, [ref]$r) | Out-Null
    $lines += "hwnd=$h rect=$($r.L),$($r.T),$($r.R),$($r.B)"
    $f = Click $h 960 466
    $lines += "focused=$f"
    Start-Sleep -Milliseconds 2200
    Shot 'C:\px-signup\s1.png'
    $lines += "fg=" + [OF]::GetForegroundWindow()
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
