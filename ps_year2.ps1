$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\year2.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class Y2 {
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
  [StructLayout(LayoutKind.Sequential)]
  public struct KEYBDINPUT { public ushort wVk; public ushort wScan; public uint dwFlags; public uint time; public IntPtr dwExtraInfo; }
  [StructLayout(LayoutKind.Sequential)]
  public struct MOUSEINPUT { public int dx; public int dy; public uint mouseData; public uint dwFlags; public uint time; public IntPtr dwExtraInfo; }
  [StructLayout(LayoutKind.Sequential)]
  public struct HARDWAREINPUT { public uint uMsg; public ushort wParamL; public ushort wParamH; }
  [StructLayout(LayoutKind.Explicit)]
  public struct INPUTUNION { [FieldOffset(0)] public KEYBDINPUT ki; [FieldOffset(0)] public MOUSEINPUT mi; [FieldOffset(0)] public HARDWAREINPUT hi; }
  [StructLayout(LayoutKind.Sequential)]
  public struct INPUT { public uint type; public INPUTUNION u; }
  [DllImport("user32.dll")] public static extern uint SendInput(uint n, INPUT[] arr, int size);
  public static void UniChar(char c) {
    INPUT[] a = new INPUT[2];
    a[0].type = 1; a[1].type = 1;
    a[0].u.ki.wScan = c; a[0].u.ki.dwFlags = 0x0004;
    a[1].u.ki.wScan = c; a[1].u.ki.dwFlags = 0x0004 | 0x0002;
    SendInput(2, a, Marshal.SizeOf(typeof(INPUT)));
  }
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
  $cb = [Y2+EnumProc]{
      param($h, $l)
      if (-not [Y2]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [Y2]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [Y2]::ShowWindow($h, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [Y2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function Press([int]$x, [int]$y) {
  [Y2]::SetCursorPos($x - 40, $y - 25) | Out-Null
  Start-Sleep -Milliseconds 180
  [Y2]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 300
  [Y2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [Y2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 650
}
function TripleClick([int]$x, [int]$y) {
  [Y2]::SetCursorPos($x - 40, $y - 25) | Out-Null
  Start-Sleep -Milliseconds 200
  [Y2]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 300
  for ($i = 0; $i -lt 3; $i++) {
    [Y2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 70
    [Y2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 90
  }
  Start-Sleep -Milliseconds 500
}
function TypeUni([string]$s) {
  foreach ($ch in $s.ToCharArray()) { [Y2]::UniChar($ch); Start-Sleep -Milliseconds 85 }
}
try {
    $lines += "hidden=" + (HideConsoles)
    $script:hwnd = [IntPtr]::Zero
    $cb = [Y2+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [Y2]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [Y2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([Y2]::IsIconic($h)) { [Y2]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 600 }
    [Y2]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    [Y2]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 500
    for ($k = 0; $k -lt 9; $k++) { Press 1092 520 }
    Start-Sleep -Milliseconds 800
    Shot 'C:\px-signup\y21.png'
    Press 960 608
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\y22.png'
    $name = 'DuyApp' + (Get-Random -Minimum 10000 -Maximum 99999)
    $pass = 'Xk9mQ2vT7p'
    "name=$name pass=$pass" | Out-File 'C:\px-signup\cred11.txt' -Encoding ascii
    TripleClick 960 291
    TypeUni $name
    Start-Sleep -Milliseconds 600
    Press 960 369
    TypeUni $pass
    Start-Sleep -Milliseconds 600
    Shot 'C:\px-signup\y23.png'
    $lines += "done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
