$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WX3 {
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
  # glide in so the engine's hover/hit-test follows the pointer
  for ($i = 1; $i -le 6; $i++) {
    [WX3]::SetCursorPos(($x - 90 + [int](90 * $i / 6)), $y) | Out-Null
    Start-Sleep -Milliseconds 45
  }
  Start-Sleep -Milliseconds 250
  [WX3]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 130
  [WX3]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
function TypeUni([string]$s) {
  foreach ($ch in $s.ToCharArray()) { [WX3]::UniChar($ch); Start-Sleep -Milliseconds 70 }
}
$script:hwnd = [IntPtr]::Zero
$cb = [WX3+EnumProc]{
    param($h, $l)
    if (-not [WX3]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WX3]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[WX3]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
[WX3]::ShowWindow($h, 3) | Out-Null
[WX3]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
$fg = [WX3]::GetForegroundWindow()
$fpid = 0
$ftid = [WX3]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WX3]::GetCurrentThreadId()
[WX3]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WX3]::BringWindowToTop($h) | Out-Null
[WX3]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 300
[WX3]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 800
$name = 'DuyApp' + (Get-Random -Minimum 10000 -Maximum 99999)
$pass = 'Xk9mQ2vT7p'
"name=$name pass=$pass" | Out-File 'C:\px-signup\cred.txt' -Encoding ascii
# close the dirty modal (X in header), then reopen clean
Click 720 120
Start-Sleep -Seconds 2
Shot 'C:\px-signup\cr0.png'
Click 960 464
Start-Sleep -Seconds 3
Shot 'C:\px-signup\cr1.png'
# Birthday
Click 960 218
TypeUni '01/01/2012'
Start-Sleep -Milliseconds 700
Shot 'C:\px-signup\cr2.png'
# Username
Click 960 288
TypeUni $name
Start-Sleep -Milliseconds 700
Shot 'C:\px-signup\cr3.png'
# Password
Click 960 381
TypeUni $pass
Start-Sleep -Milliseconds 700
Shot 'C:\px-signup\cr4.png'
# Submit
Click 960 561
Start-Sleep -Seconds 8
Shot 'C:\px-signup\cr5.png'
