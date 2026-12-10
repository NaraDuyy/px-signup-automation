$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\logclick.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class LC {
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
  $cb = [LC+EnumProc]{
      param($h, $l)
      if (-not [LC]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [LC]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [LC]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [LC]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function MoveRel([int]$tx, [int]$ty) {
  $cur = New-Object LC+POINT
  [LC]::SetCursorPos(5, 5) | Out-Null
  Start-Sleep -Milliseconds 150
  [LC]::GetCursorPos([ref]$cur) | Out-Null
  $x = $cur.X; $y = $cur.Y
  $guard = 0
  while ((($x - $tx) -ne 0 -or ($y - $ty) -ne 0) -and $guard -lt 200) {
    $dx = [Math]::Max(-25, [Math]::Min(25, $tx - $x))
    $dy = [Math]::Max(-25, [Math]::Min(25, $ty - $y))
    [LC]::mouse_event(0x0001, [uint32]([int]$dx -band 0xFFFF), [uint32]([int]$dy -band 0xFFFF), 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 10
    [LC]::GetCursorPos([ref]$cur) | Out-Null
    $x = $cur.X; $y = $cur.Y
    $guard++
  }
  Start-Sleep -Milliseconds 220
}
function Press([int]$x, [int]$y) {
  MoveRel $x $y
  [LC]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 200
  [LC]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
try {
    $lines += "hidden=" + (HideConsoles)
    Press 960 582
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\x1.png'
    $lines += "after_ok roblox=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count
    $f = Get-ChildItem $env:LOCALAPPDATA\Roblox\logs\*.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $before = (Get-Item $f.FullName).Length
    $lines += "log=$($f.Name) before=$before"
    $script:hwnd = [IntPtr]::Zero
    $cb = [LC+EnumProc]{
        param($h, $l)
        if (-not [LC]::IsWindowVisible($h)) { return $true }
        $sb = New-Object System.Text.StringBuilder 256
        [LC]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [LC]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    $lines += "hwnd=$h iconic=" + ([LC]::IsIconic($h))
    if ($h -ne [IntPtr]::Zero) {
        if ([LC]::IsIconic($h)) { [LC]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 500 }
        [LC]::ShowWindow($h, 3) | Out-Null
        [LC]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
        [LC]::SetForegroundWindow($h) | Out-Null
        Start-Sleep -Milliseconds 800
        Press 960 466
        Start-Sleep -Seconds 4
        Shot 'C:\px-signup\x2.png'
        $after = (Get-Item $f.FullName).Length
        $lines += "after_click=$after delta=" + ($after - $before)
        $lines += "--- new log lines ---"
        $lines += (Get-Content $f.FullName -Tail 18)
    }
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
