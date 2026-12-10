$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\dismiss.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class DM {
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
  $script:hid = 0
  $cb = [DM+EnumProc]{
      param($h, $l)
      if (-not [DM]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [DM]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [DM]::ShowWindow($h, 0) | Out-Null
          $script:hid++
      }
      return $true
  }
  [DM]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:hid
}
function KillDialogs {
  # close the ms-gamingoverlay "new app" dialog and any shell popups by class
  $script:killed = 0
  $cb = [DM+EnumProc]{
      param($h, $l)
      if (-not [DM]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [DM]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'Shell_TrayWnd' -or $cls -eq 'Progman' -or $cls -eq 'WorkerW') { return $true }
      $tb = New-Object System.Text.StringBuilder 256
      [DM]::GetWindowText($h, $tb, 256) | Out-Null
      $title = $tb.ToString()
      if ($title -match 'ms-gamingoverlay' -or $title -match 'new app to open') {
          $script:killed++
          [DM]::SetForegroundWindow($h) | Out-Null
          Start-Sleep -Milliseconds 200
      }
      return $true
  }
  [DM]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:killed
}
function MoveRel([int]$tx, [int]$ty) {
  $cur = New-Object DM+POINT
  [DM]::SetCursorPos(5, 5) | Out-Null
  Start-Sleep -Milliseconds 150
  [DM]::GetCursorPos([ref]$cur) | Out-Null
  $x = $cur.X; $y = $cur.Y
  $guard = 0
  while ((($x - $tx) -ne 0 -or ($y - $ty) -ne 0) -and $guard -lt 200) {
    $dx = [Math]::Max(-25, [Math]::Min(25, $tx - $x))
    $dy = [Math]::Max(-25, [Math]::Min(25, $ty - $y))
    [DM]::mouse_event(0x0001, [uint32]([int]$dx -band 0xFFFF), [uint32]([int]$dy -band 0xFFFF), 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 10
    [DM]::GetCursorPos([ref]$cur) | Out-Null
    $x = $cur.X; $y = $cur.Y
    $guard++
  }
  Start-Sleep -Milliseconds 200
}
function Tap([int]$x, [int]$y) {
  MoveRel $x $y
  [DM]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 130
  [DM]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 700
}
try {
    $lines += "hidden=" + (HideConsoles)
    $lines += "dialogs=" + (KillDialogs)
    Start-Sleep -Milliseconds 500
    Shot 'C:\px-signup\h0.png'
    # OK on the ms-gamingoverlay dialog
    Tap 1018 476
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\h1.png'
    # Create Account in the windowed layout
    Tap 592 528
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\h2.png'
    $lines += "dismiss_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
