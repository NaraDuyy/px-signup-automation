$out = 'C:\px-signup\rapid.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class RP {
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
  $cb = [RP+EnumProc]{
      param($h, $l)
      if (-not [RP]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [RP]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [RP]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [RP]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
try {
    $lines += "hidden=" + (HideConsoles)
    $script:hwnd = [IntPtr]::Zero
    $cb = [RP+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [RP]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [RP]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    $lines += "hwnd=$h exists=" + ($h -ne [IntPtr]::Zero)
    if ($h -eq [IntPtr]::Zero) {
        $lines | Out-File $out -Encoding ascii
        return
    }
    if ([RP]::IsIconic($h)) { [RP]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 700 }
    [RP]::ShowWindow($h, 3) | Out-Null
    [RP]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    $fg = [RP]::GetForegroundWindow()
    if ($fg -ne $h) {
      $p = 0
      $ftid = [RP]::GetWindowThreadProcessId($fg, [ref]$p)
      $mtid = [RP]::GetCurrentThreadId()
      [RP]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
      [RP]::BringWindowToTop($h) | Out-Null
      [RP]::SetForegroundWindow($h) | Out-Null
      Start-Sleep -Milliseconds 200
      [RP]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    }
    Start-Sleep -Milliseconds 900
    $cur = New-Object RP+POINT
    for ($i = 1; $i -le 6; $i++) {
        $x = 950 + (($i % 3) * 8)
        [RP]::SetCursorPos($x - 30, 440) | Out-Null
        Start-Sleep -Milliseconds 120
        [RP]::SetCursorPos($x, 466) | Out-Null
        Start-Sleep -Milliseconds 260
        [RP]::GetCursorPos([ref]$cur) | Out-Null
        [RP]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
        Start-Sleep -Milliseconds 90
        [RP]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
        Start-Sleep -Milliseconds 800
        $lines += ("click" + $i + " at=" + $cur.X + "," + $cur.Y + " fg=" + ([RP]::GetForegroundWindow() -eq $h))
    }
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\rap1.png'
    $lines += "done iconic=" + ([RP]::IsIconic($h))
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
