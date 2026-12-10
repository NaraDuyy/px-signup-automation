$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
. C:\px-signup\padcmd.ps1
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class FIL {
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
  public static void UniChar(char ch) {
    INPUT[] a = new INPUT[2];
    a[0].type = 1; a[0].u.ki.wVk = 0; a[0].u.ki.wScan = (ushort)ch; a[0].u.ki.dwFlags = 0x0004;
    a[1].type = 1; a[1].u.ki.wVk = 0; a[1].u.ki.wScan = (ushort)ch; a[1].u.ki.dwFlags = 0x0006;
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
  [FIL]::AbsMove($x, $y)
  Start-Sleep -Milliseconds 400
  [FIL]::Btn(0x0002)
  Start-Sleep -Milliseconds 90
  [FIL]::Btn(0x0004)
  Start-Sleep -Milliseconds 650
}
function TypeText([string]$t) {
  foreach ($ch in $t.ToCharArray()) {
    [FIL]::UniChar($ch)
    Start-Sleep -Milliseconds 55
  }
  Start-Sleep -Milliseconds 350
}
$out = 'C:\px-signup\fill7.txt'
$lines = @()
try {
    $cred = Get-Content 'C:\px-signup\cred.txt' -Raw
    $name = ([regex]::Match($cred, 'name=(\S+)')).Groups[1].Value
    $pw = ([regex]::Match($cred, 'pass=(\S+)')).Groups[1].Value
    $lines += "name_len=" + $name.Length + " pw_len=" + $pw.Length
    Get-Process cmd -ErrorAction SilentlyContinue | Stop-Process -Force
    [void][FIL]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    $cb = [FIL+EnumProc]{
        param($w, $l)
        if (-not [FIL]::IsWindowVisible($w)) { return $true }
        $sb = New-Object System.Text.StringBuilder 256
        [FIL]::GetClassName($w, $sb, 256) | Out-Null
        $cls = $sb.ToString()
        if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS') { [FIL]::ShowWindow($w, 0) | Out-Null }
        return $true
    }
    [FIL]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $script:hwnd = [IntPtr]::Zero
    $cb2 = [FIL+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [FIL]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [FIL]::EnumWindows($cb2, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([FIL]::IsIconic($h)) { [FIL]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 900 }
    for ($i = 0; $i -lt 6; $i++) { if ([FIL]::GetForegroundWindow() -eq $h) { break }; [FIL]::SwitchToThisWindow($h, $true); Start-Sleep -Milliseconds 400 }
    $lines += "fg=" + ([FIL]::GetForegroundWindow() -eq $h)
    Click 952 290
    TypeText $name
    Shot 'C:\px-signup\v1.png'
    $lines += "user_typed"
    Click 952 382
    TypeText $pw
    Shot 'C:\px-signup\v2.png'
    $lines += "pw_typed"
    Click 952 564
    Start-Sleep -Seconds 6
    Shot 'C:\px-signup\v3.png'
    Start-Sleep -Seconds 6
    Shot 'C:\px-signup\v4.png'
    $lines += "submitted"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
