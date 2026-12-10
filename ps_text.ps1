$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WS2 {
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
  [DllImport("user32.dll")] public static extern uint MapVirtualKey(uint code, uint type);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern ushort VkKeyScan(char ch);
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

  public static void ScanKey(ushort scan, bool up) {
    INPUT[] a = new INPUT[1];
    a[0].type = 1;
    a[0].u.ki.wScan = scan;
    a[0].u.ki.dwFlags = 0x0008 | (up ? 0x0002u : 0u);
    SendInput(1, a, Marshal.SizeOf(typeof(INPUT)));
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
  [WS2]::SetCursorPos($x - 30, $y - 8) | Out-Null
  Start-Sleep -Milliseconds 200
  [WS2]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 450
  [WS2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 130
  [WS2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
$out = 'C:\px-signup\text.txt'
$lines = @()
$script:hwnd = [IntPtr]::Zero
$cb = [WS2+EnumProc]{
    param($h, $l)
    if (-not [WS2]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WS2]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[WS2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
[WS2]::ShowWindow($h, 3) | Out-Null
[WS2]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
$fg = [WS2]::GetForegroundWindow()
$fpid = 0
$ftid = [WS2]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WS2]::GetCurrentThreadId()
[WS2]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WS2]::BringWindowToTop($h) | Out-Null
[WS2]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 300
[WS2]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 700
$lines += "fg_ok=" + ([WS2]::GetForegroundWindow() -eq $h)
# focus username field
Click 962 287
# 1) scancode-level SendInput
foreach ($ch in 'Qw7zz'.ToCharArray()) {
    $scan = [byte][WS2]::MapVirtualKey([uint32][char]::ToUpper($ch), 0)
    [WS2]::ScanKey([uint16]$scan, $false)
    Start-Sleep -Milliseconds 40
    [WS2]::ScanKey([uint16]$scan, $true)
    Start-Sleep -Milliseconds 60
}
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\s1.png'
# 2) posted WM_CHAR straight to the window
foreach ($ch in 'Kk9zz'.ToCharArray()) {
    [WS2]::PostMessage($h, 0x0102, [IntPtr][int][char]$ch, [IntPtr]1) | Out-Null
    Start-Sleep -Milliseconds 60
}
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\s2.png'
$lines += "sent_both"
$lines | Out-File $out -Encoding ascii
