$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WC2 {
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
function Click([int]$x, [int]$y) {
  [WC2]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 400
  [WC2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 120
  [WC2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 800
}
function TypeUni([string]$s, [int]$delay) {
  foreach ($ch in $s.ToCharArray()) { [WC2]::UniChar($ch); Start-Sleep -Milliseconds $delay }
}
$script:hwnd = [IntPtr]::Zero
$cb = [WC2+EnumProc]{
    param($h, $l)
    if (-not [WC2]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WC2]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[WC2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
[WC2]::ShowWindow($h, 3) | Out-Null
[WC2]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
$fg = [WC2]::GetForegroundWindow()
$fpid = 0
$ftid = [WC2]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WC2]::GetCurrentThreadId()
[WC2]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WC2]::BringWindowToTop($h) | Out-Null
[WC2]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 300
[WC2]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 800
# click the username field and erase with unicode backspaces
Click 960 288
for ($i = 0; $i -lt 45; $i++) { [WC2]::UniChar([char]0x08); Start-Sleep -Milliseconds 45 }
Start-Sleep -Milliseconds 600
Shot 'C:\px-signup\cl1.png'
$name = 'DuyApp' + (Get-Random -Minimum 10000 -Maximum 99999)
TypeUni $name 70
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\cl2.png'
$name | Out-File 'C:\px-signup\uname.txt' -Encoding ascii
