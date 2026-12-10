$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\dbl.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class DB {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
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
function Focus-App([IntPtr]$h) {
  $fg = [DB]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [DB]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [DB]::GetCurrentThreadId()
    [DB]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [DB]::BringWindowToTop($h) | Out-Null
    [DB]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 180
    [DB]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 220
}
function Tap([int]$x, [int]$y) {
  [DB]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [DB]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 260
}
function PressTwice([IntPtr]$h, [int]$x, [int]$y) {
  Focus-App $h
  [DB]::SetCursorPos($x - 40, $y - 20) | Out-Null
  Start-Sleep -Milliseconds 260
  [DB]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 520
  Tap $x $y
  Start-Sleep -Milliseconds 700
  Tap $x $y
  Start-Sleep -Milliseconds 900
}
function TypeUni([string]$s) {
  foreach ($ch in $s.ToCharArray()) { [DB]::UniChar($ch); Start-Sleep -Milliseconds 80 }
}
$script:hwnd = [IntPtr]::Zero
$cb = [DB+EnumProc]{
    param($h, $l)
    if (-not [DB]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [DB]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[DB]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
[DB]::ShowWindow($h, 3) | Out-Null
[DB]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
Start-Sleep -Milliseconds 900
$name = 'DuyApp' + (Get-Random -Minimum 10000 -Maximum 99999)
$pass = 'Xk9mQ2vT7p'
"name=$name pass=$pass" | Out-File 'C:\px-signup\cred6.txt' -Encoding ascii
PressTwice $h 960 214
TypeUni '01/01/2012'
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\d1.png'
PressTwice $h 960 282
TypeUni $name
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\d2.png'
PressTwice $h 960 366
TypeUni $pass
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\d3.png'
"done" | Out-File $out -Encoding ascii
