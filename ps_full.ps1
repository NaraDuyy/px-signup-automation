$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\full.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class FU {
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
  $fg = [FU]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [FU]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [FU]::GetCurrentThreadId()
    [FU]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [FU]::BringWindowToTop($h) | Out-Null
    [FU]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 200
    [FU]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 220
}
function MoveRel([int]$tx, [int]$ty) {
  $cur = New-Object FU+POINT
  [FU]::SetCursorPos(5, 5) | Out-Null
  Start-Sleep -Milliseconds 180
  [FU]::GetCursorPos([ref]$cur) | Out-Null
  $x = $cur.X; $y = $cur.Y
  $guard = 0
  while ((($x - $tx) -ne 0 -or ($y - $ty) -ne 0) -and $guard -lt 200) {
    $dx = [Math]::Max(-25, [Math]::Min(25, $tx - $x))
    $dy = [Math]::Max(-25, [Math]::Min(25, $ty - $y))
    [FU]::mouse_event(0x0001, [uint32]$dx, [uint32]$dy, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 10
    [FU]::GetCursorPos([ref]$cur) | Out-Null
    $x = $cur.X; $y = $cur.Y
    $guard++
  }
  Start-Sleep -Milliseconds 200
}
function Tap([int]$x, [int]$y) {
  MoveRel $x $y
  [FU]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 120
  [FU]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 600
}
function TypeUni([string]$s) {
  foreach ($ch in $s.ToCharArray()) { [FU]::UniChar($ch); Start-Sleep -Milliseconds 80 }
}
try {
    Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 7
    $env:HTTP_PROXY = 'http://127.0.0.1:8888'
    $env:HTTPS_PROXY = 'http://127.0.0.1:8888'
    $exe = Join-Path $env:LOCALAPPDATA 'Roblox\Versions\version-2366ba214ec740ca\RobloxPlayerBeta.exe'
    $p = Start-Process -FilePath $exe -PassThru
    $lines += "pid=" + $p.Id
    Start-Sleep -Seconds 45
    $script:hwnd = [IntPtr]::Zero
    for ($i = 0; $i -lt 15; $i++) {
        $cb = [FU+EnumProc]{
            param($h, $l)
            if (-not [FU]::IsWindowVisible($h)) { return $true }
            $sb = New-Object System.Text.StringBuilder 256
            [FU]::GetClassName($h, $sb, 256) | Out-Null
            if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
            return $true
        }
        [FU]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
        if ($script:hwnd -ne [IntPtr]::Zero) { break }
        Start-Sleep -Seconds 2
    }
    $h = $script:hwnd
    [FU]::ShowWindow($h, 3) | Out-Null
    [FU]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    Start-Sleep -Seconds 2
    Front $h
    Start-Sleep -Seconds 3
    Tap 960 466
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\u1.png'
    Tap 960 220
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\u2.png'
    for ($k = 0; $k -lt 9; $k++) {
        Tap 1072 520
        Start-Sleep -Milliseconds 500
    }
    Shot 'C:\px-signup\u3.png'
    Tap 960 608
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\u4.png'
    $name = 'DuyApp' + (Get-Random -Minimum 10000 -Maximum 99999)
    $pass = 'Xk9mQ2vT7p'
    "name=$name pass=$pass" | Out-File 'C:\px-signup\cred9.txt' -Encoding ascii
    Tap 960 289
    TypeUni $name
    Start-Sleep -Milliseconds 700
    Tap 960 369
    TypeUni $pass
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\u5.png'
    $lines += "flow_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
