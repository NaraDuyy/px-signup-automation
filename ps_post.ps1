$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\post.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class PM {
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
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ScreenToClient(IntPtr h, ref POINT p);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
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
  $cb = [PM+EnumProc]{
      param($h, $l)
      if (-not [PM]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [PM]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [PM]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [PM]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function Restore([IntPtr]$h) {
  if ([PM]::IsIconic($h)) { [PM]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 600 }
  [PM]::ShowWindow($h, 5) | Out-Null
  [PM]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
  $fg = [PM]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [PM]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [PM]::GetCurrentThreadId()
    [PM]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [PM]::BringWindowToTop($h) | Out-Null
    [PM]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 200
    [PM]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 600
}
function PostClick([IntPtr]$h, [int]$sx, [int]$sy) {
  $p = New-Object PM+POINT
  $p.X = $sx; $p.Y = $sy
  [PM]::ScreenToClient($h, [ref]$p) | Out-Null
  $lp = [IntPtr](($p.Y -shl 16) -bor ($p.X -band 0xFFFF))
  [PM]::PostMessage($h, 0x0200, [IntPtr]::Zero, [IntPtr](($p.Y -shl 16) -bor ($p.X -band 0xFFFF))) | Out-Null
  Start-Sleep -Milliseconds 150
  [PM]::PostMessage($h, 0x0201, [IntPtr]1, $lp) | Out-Null
  Start-Sleep -Milliseconds 120
  [PM]::PostMessage($h, 0x0202, [IntPtr]::Zero, $lp) | Out-Null
  Start-Sleep -Milliseconds 900
  return ("client=" + $p.X + "," + $p.Y)
}
try {
    $lines += "hidden=" + (HideConsoles)
    $script:hwnd = [IntPtr]::Zero
    $cb = [PM+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [PM]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [PM]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    Restore $h
    Shot 'C:\px-signup\pb0.png'
    $r1 = PostClick $h 960 466
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\pb1.png'
    $r2 = PostClick $h 960 480
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\pb2.png'
    $lines += "r1=$r1 r2=$r2 iconic=" + ([PM]::IsIconic($h))
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
