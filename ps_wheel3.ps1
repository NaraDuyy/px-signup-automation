$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\wheel3.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class W6 {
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
  $cb = [W6+EnumProc]{
      param($h, $l)
      if (-not [W6]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [W6]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [W6]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [W6]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function FocusApp([IntPtr]$h) {
  for ($i = 0; $i -lt 6; $i++) {
    if ([W6]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [W6]::GetForegroundWindow()
    $p = 0
    $ftid = [W6]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [W6]::GetCurrentThreadId()
    [W6]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [W6]::BringWindowToTop($h) | Out-Null
    [W6]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 120
    [W6]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 250
  }
  return ([W6]::GetForegroundWindow() -eq $h)
}
function Click([IntPtr]$h, [int]$x, [int]$y) {
  [W6]::SetCursorPos($x - 30, $y - 15) | Out-Null
  Start-Sleep -Milliseconds 180
  [W6]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 280
  [void](FocusApp $h)
  [W6]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [W6]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
try {
    Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 6
    $env:HTTP_PROXY = 'http://127.0.0.1:8888'
    $env:HTTPS_PROXY = 'http://127.0.0.1:8888'
    $exe = Join-Path $env:LOCALAPPDATA 'Roblox/Versions/version-2366ba214ec740ca/RobloxPlayerBeta.exe'
    $p = Start-Process -FilePath $exe -PassThru
    $lines += "pid=" + $p.Id
    Start-Sleep -Seconds 42
    Start-Sleep -Milliseconds 1400
    HideConsoles | Out-Null
    $script:hwnd = [IntPtr]::Zero
    $cb = [W6+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [W6]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [W6]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([W6]::IsIconic($h)) { [W6]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 600 }
    [W6]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    [void](FocusApp $h)
    Start-Sleep -Milliseconds 600
    Click $h 960 520
    Start-Sleep -Seconds 2
    Click $h 1186 222
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\w51.png'
    [W6]::SetCursorPos(1092, 470) | Out-Null
    Start-Sleep -Milliseconds 200
    [W6]::SetCursorPos(1092, 498) | Out-Null
    Start-Sleep -Milliseconds 400
    [void](FocusApp $h)
    for ($i = 0; $i -lt 10; $i++) {
        [W6]::mouse_event(0x0800, 0, 0, [uint32]4294967176, [IntPtr]::Zero)
        Start-Sleep -Milliseconds 220
    }
    Start-Sleep -Milliseconds 1000
    Shot 'C:\px-signup\w52.png'
    $lines += "wheel_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
