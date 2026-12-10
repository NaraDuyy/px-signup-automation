$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\online.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class OL {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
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
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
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
function Sweep {
  $script:n = 0
  $cb = [OL+EnumProc]{
      param($h, $l)
      if (-not [OL]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [OL]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [OL]::ShowWindow($h, 0) | Out-Null
          $script:n++
          return $true
      }
      if ($cls -eq 'Shell_TrayWnd' -or $cls -eq 'Progman' -or $cls -eq 'WorkerW') { return $true }
      if ($cls -eq 'WINDOWSCLIENT') { return $true }
      $tb = New-Object System.Text.StringBuilder 256
      [OL]::GetWindowText($h, $tb, 256) | Out-Null
      $t = $tb.ToString()
      foreach ($p in @('WebView2 host', 'Software Update', 'ms-gamingoverlay', 'new app to open', 'is available!', 'Task Manager')) {
          if ($t -like ('*' + $p + '*')) {
              [OL]::PostMessage($h, 0x0010, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null
              $script:n++
              break
          }
      }
      return $true
  }
  [OL]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function Front([IntPtr]$h) {
  $fg = [OL]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [OL]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [OL]::GetCurrentThreadId()
    [OL]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [OL]::BringWindowToTop($h) | Out-Null
    [OL]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 200
    [OL]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 220
}
function MoveRel([int]$tx, [int]$ty) {
  $cur = New-Object OL+POINT
  [OL]::SetCursorPos(5, 5) | Out-Null
  Start-Sleep -Milliseconds 150
  [OL]::GetCursorPos([ref]$cur) | Out-Null
  $x = $cur.X; $y = $cur.Y
  $guard = 0
  while ((($x - $tx) -ne 0 -or ($y - $ty) -ne 0) -and $guard -lt 200) {
    $dx = [Math]::Max(-25, [Math]::Min(25, $tx - $x))
    $dy = [Math]::Max(-25, [Math]::Min(25, $ty - $y))
    [OL]::mouse_event(0x0001, [uint32]([int]$dx -band 0xFFFF), [uint32]([int]$dy -band 0xFFFF), 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 10
    [OL]::GetCursorPos([ref]$cur) | Out-Null
    $x = $cur.X; $y = $cur.Y
    $guard++
  }
  Start-Sleep -Milliseconds 200
}
function Tap([int]$x, [int]$y) {
  MoveRel $x $y
  [OL]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 130
  [OL]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 800
}
try {
    $lines += "sweep=" + (Sweep)
    Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 6
    $env:HTTP_PROXY = 'http://127.0.0.1:8888'
    $env:HTTPS_PROXY = 'http://127.0.0.1:8888'
    $exe = Join-Path $env:LOCALAPPDATA 'Roblox\Versions\version-2366ba214ec740ca\RobloxPlayerBeta.exe'
    $p = Start-Process -FilePath $exe -PassThru
    $lines += "pid=" + $p.Id
    Start-Sleep -Seconds 45
    $f = Get-ChildItem $env:LOCALAPPDATA\Roblox\logs\*.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $t = Get-Content $f.FullName -Tail 600
    $lines += "flags=" + @($t | Select-String -Pattern 'Successfully loaded flags').Count + " fail=" + @($t | Select-String -Pattern 'NetFail|ConnectFail').Count
    $script:hwnd = [IntPtr]::Zero
    for ($i = 0; $i -lt 12; $i++) {
        $cb = [OL+EnumProc]{
            param($h, $l)
            if (-not [OL]::IsWindowVisible($h)) { return $true }
            $sb = New-Object System.Text.StringBuilder 256
            [OL]::GetClassName($h, $sb, 256) | Out-Null
            if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
            return $true
        }
        [OL]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
        if ($script:hwnd -ne [IntPtr]::Zero) { break }
        Start-Sleep -Seconds 2
    }
    $h = $script:hwnd
    $lines += "hwnd=$h"
    $lines += "sweep2=" + (Sweep)
    Front $h
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\p0.png'
    Tap 960 466
    Start-Sleep -Seconds 2
    Tap 960 466
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\p1.png'
    $lines += "online_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
