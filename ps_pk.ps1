$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class PK {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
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
  $cb = [PK+EnumProc]{
      param($w, $l)
      if (-not [PK]::IsWindowVisible($w)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [PK]::GetClassName($w, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [PK]::ShowWindow($w, 0) | Out-Null }
      return $true
  }
  [PK]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
}
function AClick([int]$x, [int]$y) {
  [PK]::AbsMove($x - 8, $y - 4)
  Start-Sleep -Milliseconds 120
  [PK]::AbsMove($x, $y)
  Start-Sleep -Milliseconds 200
  [PK]::Btn(0x0002)
  Start-Sleep -Milliseconds 65
  [PK]::Btn(0x0004)
  Start-Sleep -Milliseconds 300
}
function Key([byte]$vk) {
  [PK]::keybd_event($vk, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 55
  [PK]::keybd_event($vk, 0, 2, [IntPtr]::Zero)
}
$out = 'C:\px-signup\pk.txt'
$lines = @()
try {
    [void][PK]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    HideConsoles
    Start-Sleep -Milliseconds 600
    $script:hwnd = [IntPtr]::Zero
    $cb = [PK+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [PK]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [PK]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([PK]::IsIconic($h)) { [PK]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 900 }
    if (-not [PK]::IsZoomed($h)) { [PK]::ShowWindow($h, 3) | Out-Null; Start-Sleep -Milliseconds 1200 }
    [PK]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    for ($i = 0; $i -lt 6; $i++) { if ([PK]::GetForegroundWindow() -eq $h) { break }; [PK]::SwitchToThisWindow($h, $true); Start-Sleep -Milliseconds 300 }
    $lines += "fg=" + ([PK]::GetForegroundWindow() -eq $h)
    Start-Sleep -Milliseconds 400
    for ($i = 0; $i -lt 11; $i++) {
        AClick 1080 506
        Key ([byte]0x28)
        Start-Sleep -Milliseconds 420
    }
    Start-Sleep -Milliseconds 500
    Shot 'C:\px-signup\k1a.png'
    # try to commit by clicking the highlighted day value
    AClick 958 506
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\k2a.png'
    AClick 958 606
    Start-Sleep -Milliseconds 1400
    Shot 'C:\px-signup\k3a.png'
    $lines += "picker_stepped"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
