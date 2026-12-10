$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class FN {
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
  $cb = [FN+EnumProc]{
      param($h, $l)
      $sb = New-Object System.Text.StringBuilder 256
      [FN]::GetClassName($h, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [FN]::ShowWindow($h, 0) | Out-Null }
      return $true
  }
  [FN]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
}
function FocusApp([IntPtr]$h) {
  for ($i = 0; $i -lt 8; $i++) {
    if ([FN]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [FN]::GetForegroundWindow()
    $p = 0
    $ftid = [FN]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [FN]::GetCurrentThreadId()
    [FN]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [FN]::BringWindowToTop($h) | Out-Null
    [FN]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 150
    [FN]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 250
  }
  return ([FN]::GetForegroundWindow() -eq $h)
}
function Click([IntPtr]$h, [int]$x, [int]$y) {
  [FN]::SetCursorPos($x - 25, $y - 12) | Out-Null
  Start-Sleep -Milliseconds 180
  [FN]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 300
  [void](FocusApp $h)
  [FN]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [FN]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 800
}
function TypeText([string]$s) {
  foreach ($ch in $s.ToCharArray()) {
    [FN]::UniChar($ch)
    Start-Sleep -Milliseconds 45
  }
  Start-Sleep -Milliseconds 200
}
$out = 'C:\px-signup\fill.txt'
$lines = @()
try {
    Start-Sleep -Milliseconds 1000
    HideConsoles
    $script:hwnd = [IntPtr]::Zero
    $cb = [FN+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [FN]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [FN]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([FN]::IsIconic($h)) { [FN]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 700 }
    [FN]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    Start-Sleep -Milliseconds 400
    Click $h 958 285
    TypeText $env:PS_TEST_USER
    Shot 'C:\px-signup\f1.png'
    Click $h 958 356
    TypeText 'Ply48602x!'
    Shot 'C:\px-signup\f2.png'
    Click $h 958 214
    Start-Sleep -Milliseconds 1500
    Shot 'C:\px-signup\f3.png'
    $lines += "hwnd=$h filled"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
