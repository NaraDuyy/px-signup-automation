$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\fin.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class FN {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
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
function Front([IntPtr]$h) {
  $fg = [FN]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [FN]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [FN]::GetCurrentThreadId()
    [FN]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [FN]::BringWindowToTop($h) | Out-Null
    [FN]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 180
    [FN]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 250
}
function SwipeYear([int]$times) {
  for ($n = 0; $n -lt $times; $n++) {
    [FN]::SetCursorPos(1072, 470) | Out-Null
    Start-Sleep -Milliseconds 250
    [FN]::SetCursorPos(1072, 490) | Out-Null
    Start-Sleep -Milliseconds 220
    [FN]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 150
    for ($y = 490; $y -le 750; $y += 20) {
      [FN]::SetCursorPos(1072, $y) | Out-Null
      Start-Sleep -Milliseconds 45
    }
    [FN]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 650
  }
}
function DblClick([IntPtr]$h, [int]$x, [int]$y) {
  Front $h
  [FN]::SetCursorPos($x - 30, $y - 15) | Out-Null
  Start-Sleep -Milliseconds 240
  [FN]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 480
  [FN]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [FN]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 420
  [FN]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [FN]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
function TypeUni([string]$s) {
  foreach ($ch in $s.ToCharArray()) { [FN]::UniChar($ch); Start-Sleep -Milliseconds 80 }
}
$script:hwnd = [IntPtr]::Zero
$cb = [FN+EnumProc]{
    param($h, $l)
    if (-not [FN]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [FN]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[FN]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
Front $h
$name = 'DuyApp' + (Get-Random -Minimum 10000 -Maximum 99999)
$pass = 'Xk9mQ2vT7p'
"name=$name pass=$pass" | Out-File 'C:\px-signup\cred7.txt' -Encoding ascii
SwipeYear 8
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\f1.png'
DblClick $h 960 608
Start-Sleep -Seconds 2
Shot 'C:\px-signup\f2.png'
DblClick $h 960 282
TypeUni $name
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\f3.png'
DblClick $h 960 366
TypeUni $pass
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\f4.png'
"filled" | Out-File $out -Encoding ascii
