$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WO3 {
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
  [WO3]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
  $fg = [WO3]::GetForegroundWindow()
  if ($fg -ne $h) {
    $fpid = 0
    $ftid = [WO3]::GetWindowThreadProcessId($fg, [ref]$fpid)
    $mtid = [WO3]::GetCurrentThreadId()
    [WO3]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [WO3]::BringWindowToTop($h) | Out-Null
    [WO3]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 200
    [WO3]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 300
}
function Press([IntPtr]$h, [int]$x, [int]$y) {
  Focus-App $h
  [WO3]::SetCursorPos($x - 10, $y) | Out-Null
  Start-Sleep -Milliseconds 200
  [WO3]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 400
  [WO3]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 420
  [WO3]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 1000
}
function TypeUni([string]$s) {
  foreach ($ch in $s.ToCharArray()) { [WO3]::UniChar($ch); Start-Sleep -Milliseconds 70 }
}
$script:hwnd = [IntPtr]::Zero
$cb = [WO3+EnumProc]{
    param($h, $l)
    if (-not [WO3]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WO3]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[WO3]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
[WO3]::ShowWindow($h, 3) | Out-Null
Start-Sleep -Milliseconds 900
Focus-App $h
Press $h 960 466
Start-Sleep -Seconds 3
Shot 'C:\px-signup\o1.png'
$name = 'DuyApp' + (Get-Random -Minimum 10000 -Maximum 99999)
$pass = 'Xk9mQ2vT7p'
"name=$name pass=$pass" | Out-File 'C:\px-signup\cred3.txt' -Encoding ascii
Press $h 960 214
TypeUni '01/01/2012'
Start-Sleep -Milliseconds 600
Shot 'C:\px-signup\o2.png'
Press $h 960 300
TypeUni $name
Start-Sleep -Milliseconds 600
Shot 'C:\px-signup\o3.png'
Press $h 960 391
TypeUni $pass
Start-Sleep -Milliseconds 600
Shot 'C:\px-signup\o4.png'
