$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WH3 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern void SwitchToThisWindow(IntPtr h, bool alt);
  [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint act, uint p, IntPtr v, uint winini);
  [DllImport("user32.dll")] public static extern int GetSystemMetrics(int i);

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
  public static void Wheel(int delta) {
    INPUT[] a = new INPUT[1];
    a[0].type = 0;
    a[0].u.mi.dwFlags = 0x0800;
    a[0].u.mi.mouseData = (uint)delta;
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
  $cb = [WH3+EnumProc]{
      param($w, $l)
      if (-not [WH3]::IsWindowVisible($w)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [WH3]::GetClassName($w, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [WH3]::ShowWindow($w, 0) | Out-Null }
      return $true
  }
  [WH3]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
}
$out = 'C:\px-signup\wh3.txt'
$lines = @()
try {
    [void][WH3]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    HideConsoles
    Start-Sleep -Milliseconds 500
    $script:hwnd = [IntPtr]::Zero
    $cb = [WH3+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [WH3]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [WH3]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([WH3]::IsIconic($h)) { [WH3]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 800 }
    for ($i = 0; $i -lt 5; $i++) { if ([WH3]::GetForegroundWindow() -eq $h) { break }; [WH3]::SwitchToThisWindow($h, $true); Start-Sleep -Milliseconds 300 }
    $lines += "fg=" + ([WH3]::GetForegroundWindow() -eq $h)
    # focus the year column
    [WH3]::AbsMove(1080, 506)
    Start-Sleep -Milliseconds 350
    [WH3]::Btn(0x0002); Start-Sleep -Milliseconds 80; [WH3]::Btn(0x0004)
    Start-Sleep -Milliseconds 600
    # wheel down over the year column
    for ($i = 0; $i -lt 12; $i++) {
        [WH3]::AbsMove(1080, 506)
        Start-Sleep -Milliseconds 120
        [WH3]::Wheel(-120)
        Start-Sleep -Milliseconds 220
    }
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\wc1.png'
    # confirm
    [WH3]::AbsMove(958, 606)
    Start-Sleep -Milliseconds 400
    [WH3]::Btn(0x0002); Start-Sleep -Milliseconds 90; [WH3]::Btn(0x0004)
    Start-Sleep -Milliseconds 1400
    Shot 'C:\px-signup\wc2.png'
    $lines += "wheel_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
