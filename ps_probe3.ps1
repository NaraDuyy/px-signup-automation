$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WP3 {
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
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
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
  [WP3]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 350
  [WP3]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [WP3]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 700
}
$out = 'C:\px-signup\p3.txt'
$lines = @()
$script:hwnd = [IntPtr]::Zero
$cb = [WP3+EnumProc]{
    param($h, $l)
    if (-not [WP3]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WP3]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[WP3]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
[WP3]::ShowWindow($h, 3) | Out-Null
[WP3]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
$fg = [WP3]::GetForegroundWindow()
$fpid = 0
$ftid = [WP3]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WP3]::GetCurrentThreadId()
[WP3]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WP3]::BringWindowToTop($h) | Out-Null
[WP3]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 300
[WP3]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 900
$lines += "fg_ok=" + ([WP3]::GetForegroundWindow() -eq $h)
Shot 'C:\px-signup\p3_base.png'
# A: double-click the Date field (console mode sometimes needs activation)
Click 962 212
Start-Sleep -Milliseconds 90
[WP3]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 90
[WP3]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Seconds 2
Shot 'C:\px-signup\p3_a.png'
# B: unicode-packet keystrokes into the username field
Click 962 287
foreach ($ch in 'UniPkt77'.ToCharArray()) {
    [WP3]::UniChar($ch)
    Start-Sleep -Milliseconds 70
}
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\p3_b.png'
# C: posted WM_KEYDOWN/WM_CHAR sequence into the password field
Click 962 362
foreach ($ch in 'KdPost9'.ToCharArray()) {
    $vk = [int][char]::ToUpper($ch)
    [WP3]::PostMessage($h, 0x0100, [IntPtr]$vk, [IntPtr]1) | Out-Null
    Start-Sleep -Milliseconds 40
    [WP3]::PostMessage($h, 0x0102, [IntPtr][int]$ch, [IntPtr]1) | Out-Null
    Start-Sleep -Milliseconds 40
    [WP3]::PostMessage($h, 0x0101, [IntPtr]$vk, [IntPtr]1) | Out-Null
    Start-Sleep -Milliseconds 50
}
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\p3_c.png'
$lines += "probes_done"
$lines | Out-File $out -Encoding ascii
