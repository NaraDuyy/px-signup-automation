$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class FW {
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
function FocusApp([IntPtr]$h) {
  for ($i = 0; $i -lt 10; $i++) {
    if ([FW]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [FW]::GetForegroundWindow()
    $p = 0
    $ftid = [FW]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [FW]::GetCurrentThreadId()
    [FW]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [FW]::BringWindowToTop($h) | Out-Null
    [FW]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 150
    [FW]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 300
  }
  return ([FW]::GetForegroundWindow() -eq $h)
}
function Click([IntPtr]$h, [int]$x, [int]$y) {
  [FW]::SetCursorPos($x - 18, $y - 9) | Out-Null
  Start-Sleep -Milliseconds 200
  [FW]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 300
  [void](FocusApp $h)
  Start-Sleep -Milliseconds 200
  [FW]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 80
  [FW]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
function TypeText([string]$s) {
  foreach ($ch in $s.ToCharArray()) {
    [FW]::UniChar($ch)
    Start-Sleep -Milliseconds 70
  }
  Start-Sleep -Milliseconds 300
}
$out = 'C:\px-signup\fw.txt'
$lines = @()
try {
    $script:hwnd = [IntPtr]::Zero
    $cb = [FW+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [FW]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [FW]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    $lines += "hwnd=$h"
    if ([FW]::IsIconic($h)) { [FW]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 800 }
    [FW]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    [void](FocusApp $h)
    # long settle: the UI must be fully up before synthetic input registers
    Start-Sleep -Seconds 25
    Shot 'C:\px-signup\q0.png'
    Click $h 958 284
    Shot 'C:\px-signup\q1.png'
    TypeText $env:PS_TEST_USER
    Shot 'C:\px-signup\q2.png'
    Click $h 958 360
    TypeText $env:PS_TEST_PW
    Shot 'C:\px-signup\q3.png'
    $lines += "typed_ok"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
