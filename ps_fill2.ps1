$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class F2 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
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
    a[1].u.ki.wScan = c; a[1].u.ki.dwFlags = 0x0006;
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
  $cb = [F2+EnumProc]{
      param($h, $l)
      $sb = New-Object System.Text.StringBuilder 256
      [F2]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [F2]::ShowWindow($h, 0) | Out-Null }
      return $true
  }
  [F2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
}
function FocusApp([IntPtr]$h) {
  for ($i = 0; $i -lt 10; $i++) {
    if ([F2]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [F2]::GetForegroundWindow()
    $p = 0
    $ftid = [F2]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [F2]::GetCurrentThreadId()
    [F2]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [F2]::BringWindowToTop($h) | Out-Null
    [F2]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 150
    [F2]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 300
  }
  return ([F2]::GetForegroundWindow() -eq $h)
}
function Clicks([IntPtr]$h, [int]$x, [int]$y, [int]$n) {
  [F2]::SetCursorPos($x - 25, $y - 12) | Out-Null
  Start-Sleep -Milliseconds 200
  [F2]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 350
  [void](FocusApp $h)
  Start-Sleep -Milliseconds 200
  for ($i = 0; $i -lt $n; $i++) {
    [F2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 60
    [F2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 90
  }
  Start-Sleep -Milliseconds 700
}
function TypeText([string]$s) {
  foreach ($ch in $s.ToCharArray()) {
    [F2]::UniChar($ch)
    Start-Sleep -Milliseconds 45
  }
  Start-Sleep -Milliseconds 250
}
$out = 'C:\px-signup\fill2.txt'
$lines = @()
try {
    Start-Sleep -Milliseconds 1000
    HideConsoles
    $script:hwnd = [IntPtr]::Zero
    $cb = [F2+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [F2]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [F2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([F2]::IsIconic($h)) { [F2]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 700 }
    [F2]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    Start-Sleep -Milliseconds 500
    [void](FocusApp $h)
    Shot 'C:\px-signup\g0.png'
    # username: triple-click selects existing text, then replace
    Clicks $h 958 284 3
    TypeText $env:PS_TEST_USER
    $lines += "focus_after_user=" + ([F2]::GetForegroundWindow() -eq $h)
    Shot 'C:\px-signup\g1.png'
    # password: double-click to be sure the field takes focus
    Clicks $h 958 360 2
    TypeText 'Ply48602x!'
    Shot 'C:\px-signup\g2.png'
    # birthday: click the calendar glyph on the right of the Date field
    Clicks $h 1180 214 2
    Start-Sleep -Milliseconds 1600
    Shot 'C:\px-signup\g3.png'
    $lines += "hwnd=$h done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
