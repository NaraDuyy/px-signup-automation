$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class SQ {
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
  [DllImport("user32.dll")] public static extern void SwitchToThisWindow(IntPtr h, bool alt);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint act, uint p, IntPtr v, uint winini);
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
function RawClick([int]$x, [int]$y) {
  [SQ]::SetCursorPos($x - 16, $y - 8) | Out-Null
  Start-Sleep -Milliseconds 200
  [SQ]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 350
  [SQ]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 95
  [SQ]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
$out = 'C:\px-signup\seq.txt'
$lines = @()
try {
    Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 6
    [void][SQ]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    $env:HTTP_PROXY = 'http://127.0.0.1:8888'
    $env:HTTPS_PROXY = 'http://127.0.0.1:8888'
    $exe = Join-Path $env:LOCALAPPDATA 'Roblox/Versions/version-2366ba214ec740ca/RobloxPlayerBeta.exe'
    $p = Start-Process -FilePath $exe -PassThru
    $lines += "pid=" + $p.Id
    $h = [IntPtr]::Zero
    for ($i = 0; $i -lt 120; $i++) {
        Start-Sleep -Milliseconds 500
        $script:hwnd = [IntPtr]::Zero
        $cb = [SQ+EnumProc]{
            param($w, $l)
            $sb = New-Object System.Text.StringBuilder 256
            [SQ]::GetClassName($w, $sb, 256) | Out-Null
            if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
            return $true
        }
        [SQ]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
        if ($script:hwnd -ne [IntPtr]::Zero) { $h = $script:hwnd; break }
    }
    $lines += "hwnd=$h waited=" + $i
    Start-Sleep -Seconds 30
    if ([SQ]::IsIconic($h)) { [SQ]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 900 }
    [SQ]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    for ($i = 0; $i -lt 6; $i++) {
        if ([SQ]::GetForegroundWindow() -eq $h) { break }
        [SQ]::SwitchToThisWindow($h, $true)
        Start-Sleep -Milliseconds 300
    }
    $lines += "fg_ok=" + ([SQ]::GetForegroundWindow() -eq $h)
    Start-Sleep -Milliseconds 900
    RawClick 960 466
    Start-Sleep -Milliseconds 2500
    Shot 'C:\px-signup\w1.png'
    RawClick 958 284
    foreach ($ch in ($env:PS_TEST_USER).ToCharArray()) { [SQ]::UniChar($ch); Start-Sleep -Milliseconds 60 }
    Start-Sleep -Milliseconds 400
    Shot 'C:\px-signup\w2.png'
    RawClick 958 360
    foreach ($ch in ($env:PS_TEST_PW).ToCharArray()) { [SQ]::UniChar($ch); Start-Sleep -Milliseconds 60 }
    Start-Sleep -Milliseconds 400
    Shot 'C:\px-signup\w3.png'
    $lines += "seq_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
