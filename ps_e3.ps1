$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class E3 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RR r);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern void SwitchToThisWindow(IntPtr h, bool alt);
  [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint act, uint p, IntPtr v, uint winini);
  [DllImport("user32.dll")] public static extern int GetSystemMetrics(int i);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, IntPtr extra);
  [StructLayout(LayoutKind.Sequential)] public struct RR { public int L, T, R, B; }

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
  $cb = [E3+EnumProc]{
      param($w, $l)
      if (-not [E3]::IsWindowVisible($w)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [E3]::GetClassName($w, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [E3]::ShowWindow($w, 0) | Out-Null }
      return $true
  }
  [E3]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
}
function AClick([int]$x, [int]$y, [int]$n = 1) {
  [E3]::AbsMove($x - 10, $y - 5)
  Start-Sleep -Milliseconds 140
  [E3]::AbsMove($x, $y)
  Start-Sleep -Milliseconds 240
  for ($i = 0; $i -lt $n; $i++) {
    [E3]::Btn(0x0002)
    Start-Sleep -Milliseconds 70
    [E3]::Btn(0x0004)
    Start-Sleep -Milliseconds 100
  }
  Start-Sleep -Milliseconds 600
}
function Key([byte]$vk) {
  [E3]::keybd_event($vk, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [E3]::keybd_event($vk, 0, 2, [IntPtr]::Zero)
}
function TypeText([string]$s) {
  foreach ($ch in $s.ToCharArray()) { [E3]::UniChar($ch); Start-Sleep -Milliseconds 55 }
  Start-Sleep -Milliseconds 250
}
$out = 'C:\px-signup\e3.txt'
$lines = @()
try {
    [void][E3]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    HideConsoles
    Start-Sleep -Milliseconds 600
    $script:hwnd = [IntPtr]::Zero
    $cb = [E3+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [E3]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [E3]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([E3]::IsIconic($h)) { [E3]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 900 }
    if (-not [E3]::IsZoomed($h)) { [E3]::ShowWindow($h, 3) | Out-Null; Start-Sleep -Milliseconds 1200 }
    [E3]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    for ($i = 0; $i -lt 6; $i++) { if ([E3]::GetForegroundWindow() -eq $h) { break }; [E3]::SwitchToThisWindow($h, $true); Start-Sleep -Milliseconds 300 }
    $r = New-Object E3+RR
    [E3]::GetWindowRect($h, [ref]$r) | Out-Null
    $lines += "zoom=" + [E3]::IsZoomed($h) + " rect=$($r.L),$($r.T),$($r.R),$($r.B) fg=" + ([E3]::GetForegroundWindow() -eq $h)
    Start-Sleep -Milliseconds 700
    AClick 960 466
    Start-Sleep -Milliseconds 2600
    Shot 'C:\px-signup\s1a.png'
    AClick 958 284
    TypeText $env:PS_TEST_USER
    AClick 958 360
    TypeText $env:PS_TEST_PW
    Shot 'C:\px-signup\s2a.png'
    $lines += "filled"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
