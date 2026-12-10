$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\psweep.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class PS2 {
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
  $cb = [PS2+EnumProc]{
      param($h, $l)
      if (-not [PS2]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [PS2]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [PS2]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [PS2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function FocusApp([IntPtr]$h) {
  for ($i = 0; $i -lt 6; $i++) {
    if ([PS2]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [PS2]::GetForegroundWindow()
    $p = 0
    $ftid = [PS2]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [PS2]::GetCurrentThreadId()
    [PS2]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [PS2]::BringWindowToTop($h) | Out-Null
    [PS2]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 120
    [PS2]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 200
  }
  return ([PS2]::GetForegroundWindow() -eq $h)
}
function Press([IntPtr]$h, [int]$x, [int]$y) {
  [PS2]::SetCursorPos($x - 40, $y - 25) | Out-Null
  Start-Sleep -Milliseconds 150
  [PS2]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 300
  [void](FocusApp $h)
  [PS2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [PS2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
try {
    Start-Sleep -Milliseconds 1500
    HideConsoles | Out-Null
    $script:hwnd = [IntPtr]::Zero
    $cb = [PS2+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [PS2]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [PS2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([PS2]::IsIconic($h)) { [PS2]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 500 }
    [PS2]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    [void](FocusApp $h)
    Press $h 1092 470
    Shot 'C:\px-signup\ps1.png'
    Press $h 1092 500
    Shot 'C:\px-signup\ps2.png'
    Press $h 1092 540
    Shot 'C:\px-signup\ps3.png'
    Press $h 1092 575
    Shot 'C:\px-signup\ps4.png'
    $lines += "sweep_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
