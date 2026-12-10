$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\flow3.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class F2 {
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
  $fg = [F2]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [F2]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [F2]::GetCurrentThreadId()
    [F2]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [F2]::BringWindowToTop($h) | Out-Null
    [F2]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 180
    [F2]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 220
}
function Single([IntPtr]$h, [int]$x, [int]$y) {
  Front $h
  [F2]::SetCursorPos($x - 22, $y - 11) | Out-Null
  Start-Sleep -Milliseconds 230
  [F2]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 430
  [F2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 130
  [F2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 1200
}
function Double([IntPtr]$h, [int]$x, [int]$y) {
  Front $h
  [F2]::SetCursorPos($x - 22, $y - 11) | Out-Null
  Start-Sleep -Milliseconds 230
  [F2]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 430
  [F2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [F2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 330
  [F2]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 110
  [F2]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 1300
}
try {
    Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 7
    $env:HTTP_PROXY = 'http://127.0.0.1:8888'
    $env:HTTPS_PROXY = 'http://127.0.0.1:8888'
    $exe = Join-Path $env:LOCALAPPDATA 'Roblox\Versions\version-2366ba214ec740ca\RobloxPlayerBeta.exe'
    $p = Start-Process -FilePath $exe -PassThru
    $lines += "pid=" + $p.Id
    Start-Sleep -Seconds 42
    $script:hwnd = [IntPtr]::Zero
    for ($i = 0; $i -lt 15; $i++) {
        $cb = [F2+EnumProc]{
            param($h, $l)
            if (-not [F2]::IsWindowVisible($h)) { return $true }
            $sb = New-Object System.Text.StringBuilder 256
            [F2]::GetClassName($h, $sb, 256) | Out-Null
            if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
            return $true
        }
        [F2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
        if ($script:hwnd -ne [IntPtr]::Zero) { break }
        Start-Sleep -Seconds 2
    }
    $h = $script:hwnd
    $lines += "hwnd=$h"
    [F2]::ShowWindow($h, 3) | Out-Null
    [F2]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    Start-Sleep -Seconds 2
    Front $h
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\a0.png'
    Double $h 960 483
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\c1.png'
    Double $h 960 214
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\c2.png'
    Single $h 1072 520
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\c3.png'
    Single $h 1072 520
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\c4.png'
    Single $h 1072 520
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\c5.png'
    $lines += "flow2_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
