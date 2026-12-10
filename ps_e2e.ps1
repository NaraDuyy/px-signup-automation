$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class E2 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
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
  $cb = [E2+EnumProc]{
      param($w, $l)
      if (-not [E2]::IsWindowVisible($w)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [E2]::GetClassName($w, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [E2]::ShowWindow($w, 0) | Out-Null }
      return $true
  }
  [E2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
}
function AClick([int]$x, [int]$y, [int]$n = 1) {
  [E2]::AbsMove($x - 10, $y - 5)
  Start-Sleep -Milliseconds 140
  [E2]::AbsMove($x, $y)
  Start-Sleep -Milliseconds 240
  for ($i = 0; $i -lt $n; $i++) {
    [E2]::Btn(0x0002)
    Start-Sleep -Milliseconds 70
    [E2]::Btn(0x0004)
    Start-Sleep -Milliseconds 100
  }
  Start-Sleep -Milliseconds 600
}
function Key([byte]$vk) {
  [E2]::keybd_event($vk, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [E2]::keybd_event($vk, 0, 2, [IntPtr]::Zero)
}
function TypeText([string]$s) {
  foreach ($ch in $s.ToCharArray()) { [E2]::UniChar($ch); Start-Sleep -Milliseconds 55 }
  Start-Sleep -Milliseconds 250
}
$out = 'C:\px-signup\e2e.txt'
$lines = @()
try {
    Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 6
    [void][E2]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    $env:HTTP_PROXY = 'http://127.0.0.1:8888'
    $env:HTTPS_PROXY = 'http://127.0.0.1:8888'
    $exe = Join-Path $env:LOCALAPPDATA 'Roblox/Versions/version-2366ba214ec740ca/RobloxPlayerBeta.exe'
    $p = Start-Process -FilePath $exe -PassThru
    $lines += "pid=" + $p.Id
    $h = [IntPtr]::Zero
    for ($i = 0; $i -lt 120; $i++) {
        Start-Sleep -Milliseconds 500
        $script:hwnd = [IntPtr]::Zero
        $cb = [E2+EnumProc]{
            param($w, $l)
            $sb = New-Object System.Text.StringBuilder 256
            [E2]::GetClassName($w, $sb, 256) | Out-Null
            if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
            return $true
        }
        [E2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
        if ($script:hwnd -ne [IntPtr]::Zero) { $h = $script:hwnd; break }
    }
    $lines += "hwnd=$h waited=" + $i
    Start-Sleep -Seconds 32
    HideConsoles
    if ([E2]::IsIconic($h)) { [E2]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 900 }
    [E2]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    for ($i = 0; $i -lt 6; $i++) { if ([E2]::GetForegroundWindow() -eq $h) { break }; [E2]::SwitchToThisWindow($h, $true); Start-Sleep -Milliseconds 350 }
    $lines += "fg_ok=" + ([E2]::GetForegroundWindow() -eq $h)
    Start-Sleep -Milliseconds 800
    AClick 960 466
    Start-Sleep -Milliseconds 2500
    Shot 'C:\px-signup\r1.png'
    AClick 958 284
    TypeText $env:PS_TEST_USER
    AClick 958 360
    TypeText $env:PS_TEST_PW
    Shot 'C:\px-signup\r2.png'
    AClick 1180 214
    Start-Sleep -Milliseconds 2200
    Shot 'C:\px-signup\r3.png'
    for ($i = 0; $i -lt 11; $i++) {
        AClick 1080 554
        Key ([byte]0x28)
        Start-Sleep -Milliseconds 450
    }
    Shot 'C:\px-signup\r4.png'
    AClick 958 606
    Start-Sleep -Milliseconds 1600
    Shot 'C:\px-signup\r5.png'
    $lines += "e2e_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
