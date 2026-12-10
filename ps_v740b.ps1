$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\v740b.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class V7 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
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
function HideConsoles {
  $script:n = 0
  $cb = [V7+EnumProc]{
      param($h, $l)
      if (-not [V7]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [V7]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [V7]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [V7]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function Restore([IntPtr]$h) {
  if ([V7]::IsIconic($h)) { [V7]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 600 }
  [V7]::ShowWindow($h, 5) | Out-Null
  [V7]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
  $fg = [V7]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [V7]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [V7]::GetCurrentThreadId()
    [V7]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [V7]::BringWindowToTop($h) | Out-Null
    [V7]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 200
    [V7]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 600
}
function MoveRel([int]$tx, [int]$ty) {
  $cur = New-Object V7+POINT
  [V7]::SetCursorPos(760, 300) | Out-Null
  Start-Sleep -Milliseconds 150
  [V7]::GetCursorPos([ref]$cur) | Out-Null
  $x = $cur.X; $y = $cur.Y
  $guard = 0
  while ((($x - $tx) -ne 0 -or ($y - $ty) -ne 0) -and $guard -lt 260) {
    $dx = [Math]::Max(-20, [Math]::Min(20, $tx - $x))
    $dy = [Math]::Max(-20, [Math]::Min(20, $ty - $y))
    [V7]::mouse_event(0x0001, [uint32]([int]$dx -band 0xFFFF), [uint32]([int]$dy -band 0xFFFF), 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 12
    [V7]::GetCursorPos([ref]$cur) | Out-Null
    $x = $cur.X; $y = $cur.Y
    $guard++
  }
  Start-Sleep -Milliseconds 220
}
function Press([int]$x, [int]$y) {
  MoveRel $x $y
  [V7]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 210
  [V7]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 1200
}
try {
    $lines += "hidden=" + (HideConsoles)
    Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 6
    $env:HTTP_PROXY = 'http://127.0.0.1:8888'
    $env:HTTPS_PROXY = 'http://127.0.0.1:8888'
    $exe = Join-Path $env:LOCALAPPDATA 'Roblox/Versions/version-2366ba214ec740ca/RobloxPlayerBeta.exe'
    $lines += "exe_exists=" + (Test-Path $exe)
    $p = Start-Process -FilePath $exe -PassThru
    $lines += "pid=" + $p.Id
    Start-Sleep -Seconds 40
    $f = Get-ChildItem $env:LOCALAPPDATA\Roblox\logs\*.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $lines += "log=" + $f.Name
    $script:hwnd = [IntPtr]::Zero
    for ($i = 0; $i -lt 12; $i++) {
        $cb = [V7+EnumProc]{
            param($h, $l)
            if (-not [V7]::IsWindowVisible($h)) { return $true }
            $sb = New-Object System.Text.StringBuilder 256
            [V7]::GetClassName($h, $sb, 256) | Out-Null
            if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
            return $true
        }
        [V7]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
        if ($script:hwnd -ne [IntPtr]::Zero) { break }
        Start-Sleep -Seconds 2
    }
    $h = $script:hwnd
    $lines += "hwnd=$h"
    HideConsoles | Out-Null
    Restore $h
    Start-Sleep -Milliseconds 800
    Shot 'C:\px-signup\b70.png'
    Press 960 466
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\b71.png'
    $lines += "v740b_done iconic=" + ([V7]::IsIconic($h))
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
