$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\gest.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class GS {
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
  $cb = [GS+EnumProc]{
      param($h, $l)
      if (-not [GS]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [GS]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [GS]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [GS]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function FocusApp([IntPtr]$h) {
  for ($i = 0; $i -lt 6; $i++) {
    if ([GS]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [GS]::GetForegroundWindow()
    $p = 0
    $ftid = [GS]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [GS]::GetCurrentThreadId()
    [GS]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [GS]::BringWindowToTop($h) | Out-Null
    [GS]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 120
    [GS]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 200
  }
  return ([GS]::GetForegroundWindow() -eq $h)
}
try {
    Start-Sleep -Milliseconds 1500
    HideConsoles | Out-Null
    $script:hwnd = [IntPtr]::Zero
    $cb = [GS+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [GS]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [GS]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([GS]::IsIconic($h)) { [GS]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 500 }
    [GS]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    [void](FocusApp $h)
    $lines += "fg=" + ([GS]::GetForegroundWindow() -eq $h)
    # wheel over the year cell
    [GS]::SetCursorPos(1085, 470) | Out-Null
    Start-Sleep -Milliseconds 200
    [GS]::SetCursorPos(1092, 498) | Out-Null
    Start-Sleep -Milliseconds 400
    [void](FocusApp $h)
    for ($i = 0; $i -lt 6; $i++) {
        [GS]::mouse_event(0x0800, 0, 0, [uint32]4294967176, [IntPtr]::Zero)
        Start-Sleep -Milliseconds 250
    }
    Start-Sleep -Milliseconds 800
    Shot 'C:\px-signup\gs1.png'
    # press-hold then drag down
    [GS]::SetCursorPos(1092, 498) | Out-Null
    Start-Sleep -Milliseconds 300
    [void](FocusApp $h)
    [GS]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 500
    for ($y = 498; $y -le 560; $y += 6) {
        [GS]::SetCursorPos(1092, $y) | Out-Null
        Start-Sleep -Milliseconds 40
    }
    Start-Sleep -Milliseconds 200
    [GS]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 1200
    Shot 'C:\px-signup\gs2.png'
    for ($n = 0; $n -lt 7; $n++) {
        [GS]::SetCursorPos(1092, 498) | Out-Null
        Start-Sleep -Milliseconds 250
        [void](FocusApp $h)
        [GS]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
        Start-Sleep -Milliseconds 400
        for ($yy = 498; $yy -le 560; $yy += 6) {
            [GS]::SetCursorPos(1092, $yy) | Out-Null
            Start-Sleep -Milliseconds 35
        }
        Start-Sleep -Milliseconds 150
        [GS]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
        Start-Sleep -Milliseconds 700
    }
    Shot 'C:\px-signup\gs3.png'
    [GS]::SetCursorPos(920, 583) | Out-Null
    Start-Sleep -Milliseconds 250
    [GS]::SetCursorPos(960, 608) | Out-Null
    Start-Sleep -Milliseconds 300
    [void](FocusApp $h)
    [GS]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 120
    [GS]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 1500
    Shot 'C:\px-signup\gs4.png'
    $lines += "gest2_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
