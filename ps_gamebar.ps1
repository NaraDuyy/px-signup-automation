$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\gamebar.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class GB {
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
  $cb = [GB+EnumProc]{
      param($h, $l)
      if (-not [GB]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [GB]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [GB]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [GB]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function DismissShell {
  $script:d = 0
  $cb = [GB+EnumProc]{
      param($h, $l)
      if (-not [GB]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [GB]::GetClassName($h, $sb, 256) | Out-Null
      if ($sb.ToString() -eq 'WINDOWSCLIENT') { return $true }
      $tb = New-Object System.Text.StringBuilder 256
      [GB]::GetWindowText($h, $tb, 256) | Out-Null
      $t = $tb.ToString()
      if ($t -like '*ms-gamingoverlay*' -or $t -like '*new app to open*') {
          [GB]::PostMessage($h, 0x0010, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null
          $script:d++
      }
      return $true
  }
  [GB]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:d
}
function MoveRel([int]$tx, [int]$ty) {
  $cur = New-Object GB+POINT
  [GB]::SetCursorPos(600, 700) | Out-Null
  Start-Sleep -Milliseconds 150
  [GB]::GetCursorPos([ref]$cur) | Out-Null
  $x = $cur.X; $y = $cur.Y
  $guard = 0
  while ((($x - $tx) -ne 0 -or ($y - $ty) -ne 0) -and $guard -lt 260) {
    $dx = [Math]::Max(-20, [Math]::Min(20, $tx - $x))
    $dy = [Math]::Max(-20, [Math]::Min(20, $ty - $y))
    [GB]::mouse_event(0x0001, [uint32]([int]$dx -band 0xFFFF), [uint32]([int]$dy -band 0xFFFF), 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 12
    [GB]::GetCursorPos([ref]$cur) | Out-Null
    $x = $cur.X; $y = $cur.Y
    $guard++
  }
  Start-Sleep -Milliseconds 200
}
function Press([int]$x, [int]$y) {
  MoveRel $x $y
  [GB]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 120
  [GB]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
try {
    # kill Game Bar bits and disable the features
    foreach ($n in @('GameBar', 'GameBarFTServer', 'XboxGameBarWidgets', 'GameBarPresenceWriter')) {
        Get-Process $n -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    }
    $k1 = 'HKCU:\Software\Microsoft\GameBar'
    $k2 = 'HKCU:\System\GameConfigStore'
    if (-not (Test-Path $k1)) { New-Item -Path $k1 -Force | Out-Null }
    New-ItemProperty -Path $k1 -Name 'AutoGameModeEnabled' -Value 0 -PropertyType DWord -Force | Out-Null
    New-ItemProperty -Path $k1 -Name 'UseNexusForGameBarEnabled' -Value 0 -PropertyType DWord -Force | Out-Null
    New-ItemProperty -Path $k1 -Name 'ShowStartupPanel' -Value 0 -PropertyType DWord -Force | Out-Null
    New-ItemProperty -Path $k2 -Name 'GameDVR_Enabled' -Value 0 -PropertyType DWord -Force | Out-Null
    New-ItemProperty -Path $k2 -Name 'GameDVR_FSEBehavior' -Value 2 -PropertyType DWord -Force | Out-Null
    $lines += "gamebar_regged"
    $lines += "dismissed=" + (DismissShell)
    Start-Sleep -Milliseconds 800
    $lines += "hidden=" + (HideConsoles)
    $script:hwnd = [IntPtr]::Zero
    $cb = [GB+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [GB]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [GB]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([GB]::IsIconic($h)) { [GB]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 600 }
    [GB]::ShowWindow($h, 3) | Out-Null
    [GB]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    $fg = [GB]::GetForegroundWindow()
    if ($fg -ne $h) {
      $p = 0
      $ftid = [GB]::GetWindowThreadProcessId($fg, [ref]$p)
      $mtid = [GB]::GetCurrentThreadId()
      [GB]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
      [GB]::BringWindowToTop($h) | Out-Null
      [GB]::SetForegroundWindow($h) | Out-Null
      Start-Sleep -Milliseconds 250
      [GB]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    }
    Start-Sleep -Milliseconds 700
    $lines += "fg_is_app=" + ([GB]::GetForegroundWindow() -eq $h)
    Shot 'C:\px-signup\g1.png'
    Press 960 482
    Start-Sleep -Milliseconds 1200
    $lines += "fg2=" + ([GB]::GetForegroundWindow() -eq $h)
    Shot 'C:\px-signup\g2.png'
    Press 960 466
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\g3.png'
    $lines += "done fg3=" + ([GB]::GetForegroundWindow() -eq $h)
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
