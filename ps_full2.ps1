$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\full2.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class FV {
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
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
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
function Front([IntPtr]$h) {
  $fg = [FV]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [FV]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [FV]::GetCurrentThreadId()
    [FV]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [FV]::BringWindowToTop($h) | Out-Null
    [FV]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 200
    [FV]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 220
}
function MoveRel([int]$tx, [int]$ty) {
  $cur = New-Object FV+POINT
  [FV]::SetCursorPos(5, 5) | Out-Null
  Start-Sleep -Milliseconds 180
  [FV]::GetCursorPos([ref]$cur) | Out-Null
  $x = $cur.X; $y = $cur.Y
  $guard = 0
  while ((($x - $tx) -ne 0 -or ($y - $ty) -ne 0) -and $guard -lt 200) {
    $dx = [Math]::Max(-25, [Math]::Min(25, $tx - $x))
    $dy = [Math]::Max(-25, [Math]::Min(25, $ty - $y))
    $ux = [uint32]([int]$dx -band 0xFFFF)
    $uy = [uint32]([int]$dy -band 0xFFFF)
    [FV]::mouse_event(0x0001, $ux, $uy, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 10
    [FV]::GetCursorPos([ref]$cur) | Out-Null
    $x = $cur.X; $y = $cur.Y
    $guard++
  }
  Start-Sleep -Milliseconds 200
}
function Tap([int]$x, [int]$y) {
  MoveRel $x $y
  [FV]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 120
  [FV]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 600
}
function TypeUni([string]$s) {
  foreach ($ch in $s.ToCharArray()) { [FV]::UniChar($ch); Start-Sleep -Milliseconds 80 }
}
try {
    $script:hwnd = [IntPtr]::Zero
    $cb = [FV+EnumProc]{
        param($h, $l)
        if (-not [FV]::IsWindowVisible($h)) { return $true }
        $sb = New-Object System.Text.StringBuilder 256
        [FV]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [FV]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    $lines += "hwnd=$h"
    [FV]::ShowWindow($h, 3) | Out-Null
    [FV]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    Start-Sleep -Seconds 2
    Front $h
    Start-Sleep -Seconds 2
    Tap 960 466
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\v1.png'
    Tap 960 220
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\v2.png'
    for ($k = 0; $k -lt 9; $k++) {
        Tap 1072 520
        Start-Sleep -Milliseconds 400
    }
    Shot 'C:\px-signup\v3.png'
    Tap 960 608
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\v4.png'
    $name = 'DuyApp' + (Get-Random -Minimum 10000 -Maximum 99999)
    $pass = 'Xk9mQ2vT7p'
    "name=$name pass=$pass" | Out-File 'C:\px-signup\cred9.txt' -Encoding ascii
    Tap 960 289
    TypeUni $name
    Start-Sleep -Milliseconds 700
    Tap 960 369
    TypeUni $pass
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\v5.png'
    Tap 960 543
    Start-Sleep -Seconds 12
    Shot 'C:\px-signup\v6.png'
    $lines += "flow_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
