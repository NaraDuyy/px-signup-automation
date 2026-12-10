$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class F1 {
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
  [DllImport("user32.dll")] public static extern void SwitchToThisWindow(IntPtr h, bool alt);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, IntPtr extra);
  [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint act, uint p, IntPtr v, uint winini);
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
function EnsureFg([IntPtr]$h) {
  for ($i = 0; $i -lt 5; $i++) {
    if ([F1]::GetForegroundWindow() -eq $h) { return $true }
    [F1]::SwitchToThisWindow($h, $true)
    Start-Sleep -Milliseconds 200
    if ([F1]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [F1]::GetForegroundWindow()
    $p = 0
    $ftid = [F1]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [F1]::GetCurrentThreadId()
    [F1]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [F1]::BringWindowToTop($h) | Out-Null
    [F1]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 200
    [F1]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    if ([F1]::GetForegroundWindow() -eq $h) { return $true }
    Start-Sleep -Milliseconds 200
  }
  return ([F1]::GetForegroundWindow() -eq $h)
}
function Click([IntPtr]$h, [int]$x, [int]$y) {
  [void](EnsureFg $h)
  [F1]::SetCursorPos($x - 16, $y - 8) | Out-Null
  Start-Sleep -Milliseconds 160
  [F1]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 300
  [void](EnsureFg $h)
  [F1]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 90
  [F1]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 850
}
function Key([byte]$vk) {
  [F1]::keybd_event($vk, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 55
  [F1]::keybd_event($vk, 0, 2, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 170
}
function TypeText([string]$s) {
  foreach ($ch in $s.ToCharArray()) { [F1]::UniChar($ch); Start-Sleep -Milliseconds 55 }
  Start-Sleep -Milliseconds 220
}
$out = 'C:\px-signup\f1.txt'
$lines = @()
try {
    [void][F1]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    $script:hwnd = [IntPtr]::Zero
    $cb = [F1+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [F1]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [F1]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([F1]::IsIconic($h)) { [F1]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 800 }
    [F1]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    [void](EnsureFg $h)
    Click $h 958 284
    TypeText $env:PS_TEST_USER
    Shot 'C:\px-signup\t1.png'
    Click $h 958 360
    TypeText $env:PS_TEST_PW
    Shot 'C:\px-signup\t2.png'
    Click $h 1180 214
    Start-Sleep -Milliseconds 1800
    Shot 'C:\px-signup\t3.png'
    Click $h 1080 504
    for ($i = 0; $i -lt 11; $i++) { Key ([byte]0x28) }
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\t4.png'
    Click $h 958 607
    Start-Sleep -Milliseconds 1500
    Shot 'C:\px-signup\t5.png'
    $lines += "hwnd=$h filled_and_picker"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
