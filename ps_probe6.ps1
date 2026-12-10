$out = 'C:\px-signup\p6.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class P6 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(POINT p);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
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
function Describe([IntPtr]$h) {
    if ($h -eq [IntPtr]::Zero) { return 'zero' }
    $p = 0
    [P6]::GetWindowThreadProcessId($h, [ref]$p) | Out-Null
    $sb = New-Object System.Text.StringBuilder 256
    [P6]::GetClassName($h, $sb, 256) | Out-Null
    $tb = New-Object System.Text.StringBuilder 256
    [P6]::GetWindowText($h, $tb, 256) | Out-Null
    $nm = (Get-Process -Id $p -ErrorAction SilentlyContinue).ProcessName
    $r = New-Object P6+RECT
    [P6]::GetWindowRect($h, [ref]$r) | Out-Null
    return ("hwnd=" + $h + " pid=" + $p + " proc=" + $nm + " cls=" + $sb.ToString() + " title='" + $tb.ToString() + "' en=" + [P6]::IsWindowEnabled($h) + " rect=" + $r.L + "," + $r.T + "," + $r.R + "," + $r.B)
}
$lines += "--- all WINDOWSCLIENT windows ---"
$cb = [P6+EnumProc]{
    param($h, $l)
    $sb = New-Object System.Text.StringBuilder 256
    [P6]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:lines += ("  " + (Describe $h)) }
    return $true
}
[P6]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
foreach ($pt in @(@(960,214), @(960,282), @(960,366), @(960,547))) {
    $q = New-Object P6+POINT
    $q.X = $pt[0]; $q.Y = $pt[1]
    $lines += ("wfp " + $pt[0] + "," + $pt[1] + " -> " + (Describe ([P6]::WindowFromPoint($q))))
}
# jump-based click test on the birthday field
[P6]::SetCursorPos(300, 900) | Out-Null
Start-Sleep -Milliseconds 400
[P6]::SetCursorPos(960, 214) | Out-Null
Start-Sleep -Milliseconds 700
[P6]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 120
[P6]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 1200
foreach ($ch in '123456'.ToCharArray()) { [P6]::UniChar($ch); Start-Sleep -Milliseconds 80 }
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\z1.png'
$lines | Out-File $out -Encoding ascii
