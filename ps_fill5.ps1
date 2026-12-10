$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\fill5.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class FL {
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
  $fg = [FL]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [FL]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [FL]::GetCurrentThreadId()
    [FL]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [FL]::BringWindowToTop($h) | Out-Null
    [FL]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 180
    [FL]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 220
}
function Press([IntPtr]$h, [int]$x, [int]$y) {
  Focus-App $h
  [FL]::SetCursorPos($x - 6, $y - 3) | Out-Null
  Start-Sleep -Milliseconds 170
  [FL]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 330
  [FL]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 380
  [FL]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 850
}
function TypeUni([string]$s) {
  foreach ($ch in $s.ToCharArray()) { [FL]::UniChar($ch); Start-Sleep -Milliseconds 75 }
}
$script:hwnd = [IntPtr]::Zero
$cb = [FL+EnumProc]{
    param($h, $l)
    if (-not [FL]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [FL]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[FL]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
[FL]::ShowWindow($h, 3) | Out-Null
[FL]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
Start-Sleep -Milliseconds 900
Focus-App $h
$name = 'DuyApp' + (Get-Random -Minimum 10000 -Maximum 99999)
$pass = 'Xk9mQ2vT7p'
"name=$name pass=$pass" | Out-File 'C:\px-signup\cred5.txt' -Encoding ascii
# birthday
Press $h 960 214
TypeUni '01/01/2012'
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\m1.png'
# username
Press $h 960 282
TypeUni $name
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\m2.png'
# password
Press $h 960 366
TypeUni $pass
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\m3.png'
"done pid_window=$h" | Out-File $out -Encoding ascii
