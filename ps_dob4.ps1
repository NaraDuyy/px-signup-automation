$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class DB4 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern void SwitchToThisWindow(IntPtr h, bool alt);
  [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint act, uint p, IntPtr v, uint winini);
  [DllImport("user32.dll")] public static extern int GetSystemMetrics(int i);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, IntPtr extra);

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

  public static void AbsMove(int x, int y) {
    int sw = GetSystemMetrics(0), sh = GetSystemMetrics(1);
    INPUT[] a = new INPUT[1];
    a[0].type = 0;
    a[0].u.mi.dx = (int)((long)x * 65535 / (sw - 1));
    a[0].u.mi.dy = (int)((long)y * 65535 / (sh - 1));
    a[0].u.mi.dwFlags = 0x8001;
    SendInput(1, a, Marshal.SizeOf(typeof(INPUT)));
  }
  public static void Btn(uint flags) {
    INPUT[] a = new INPUT[1];
    a[0].type = 0;
    a[0].u.mi.dwFlags = flags;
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
function HideConsoles {
  $cb = [DB4+EnumProc]{
      param($w, $l)
      if (-not [DB4]::IsWindowVisible($w)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [DB4]::GetClassName($w, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [DB4]::ShowWindow($w, 0) | Out-Null }
      return $true
  }
  [DB4]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
}
function AClick([int]$x, [int]$y) {
  [DB4]::AbsMove($x - 10, $y - 5)
  Start-Sleep -Milliseconds 130
  [DB4]::AbsMove($x, $y)
  Start-Sleep -Milliseconds 220
  [DB4]::Btn(0x0002)
  Start-Sleep -Milliseconds 70
  [DB4]::Btn(0x0004)
  Start-Sleep -Milliseconds 380
}
function Key([byte]$vk) {
  [DB4]::keybd_event($vk, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [DB4]::keybd_event($vk, 0, 2, [IntPtr]::Zero)
}
$out = 'C:\px-signup\dob4.txt'
$lines = @()
try {
    [void][DB4]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    HideConsoles
    Start-Sleep -Milliseconds 600
    $script:hwnd = [IntPtr]::Zero
    $cb = [DB4+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [DB4]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [DB4]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([DB4]::IsIconic($h)) { [DB4]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 800 }
    for ($i = 0; $i -lt 5; $i++) { if ([DB4]::GetForegroundWindow() -eq $h) { break }; [DB4]::SwitchToThisWindow($h, $true); Start-Sleep -Milliseconds 300 }
    $lines += "fg_ok=" + ([DB4]::GetForegroundWindow() -eq $h)
    Start-Sleep -Milliseconds 800
    # Phase A: slow keys
    for ($i = 0; $i -lt 6; $i++) { Key ([byte]0x28); Start-Sleep -Milliseconds 900 }
    Start-Sleep -Milliseconds 500
    Shot 'C:\px-signup\o1.png'
    # Phase B: click then key, alternating
    for ($i = 0; $i -lt 6; $i++) {
        AClick 1080 554
        Key ([byte]0x28)
        Start-Sleep -Milliseconds 500
    }
    Start-Sleep -Milliseconds 600
    Shot 'C:\px-signup\o2.png'
    $lines += "phases_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
