$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class FL {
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
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, IntPtr extra);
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
function FocusApp([IntPtr]$h) {
  for ($i = 0; $i -lt 10; $i++) {
    if ([FL]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [FL]::GetForegroundWindow()
    $p = 0
    $ftid = [FL]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [FL]::GetCurrentThreadId()
    [FL]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [FL]::BringWindowToTop($h) | Out-Null
    [FL]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 150
    [FL]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 300
  }
  return ([FL]::GetForegroundWindow() -eq $h)
}
function Click([IntPtr]$h, [int]$x, [int]$y, [int]$n = 1) {
  [FL]::SetCursorPos($x - 18, $y - 9) | Out-Null
  Start-Sleep -Milliseconds 140
  [FL]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 240
  [void](FocusApp $h)
  for ($i = 0; $i -lt $n; $i++) {
    [FL]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 65
    [FL]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 120
  }
  Start-Sleep -Milliseconds 600
}
function TypeText([string]$s) {
  foreach ($ch in $s.ToCharArray()) {
    [FL]::UniChar($ch)
    Start-Sleep -Milliseconds 55
  }
  Start-Sleep -Milliseconds 200
}
function Key([byte]$vk) {
  [FL]::keybd_event($vk, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 55
  [FL]::keybd_event($vk, 0, 2, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 160
}
$out = 'C:\px-signup\flow.txt'
$lines = @()
try {
    Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 5
    $env:HTTP_PROXY = 'http://127.0.0.1:8888'
    $env:HTTPS_PROXY = 'http://127.0.0.1:8888'
    $exe = Join-Path $env:LOCALAPPDATA 'Roblox/Versions/version-2366ba214ec740ca/RobloxPlayerBeta.exe'
    $p = Start-Process -FilePath $exe -PassThru
    $lines += "pid=" + $p.Id
    $h = [IntPtr]::Zero
    for ($i = 0; $i -lt 120; $i++) {
        Start-Sleep -Milliseconds 500
        $script:hwnd = [IntPtr]::Zero
        $cb = [FL+EnumProc]{
            param($w, $l)
            $sb = New-Object System.Text.StringBuilder 256
            [FL]::GetClassName($w, $sb, 256) | Out-Null
            if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
            return $true
        }
        [FL]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
        if ($script:hwnd -ne [IntPtr]::Zero) { $h = $script:hwnd; break }
    }
    $lines += "hwnd=$h waited=" + $i
    if ([FL]::IsIconic($h)) { [FL]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 800 }
    [FL]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    [void](FocusApp $h)
    Start-Sleep -Milliseconds 2500
    Shot 'C:\px-signup\p0.png'
    Click $h 960 466 1
    Start-Sleep -Milliseconds 2500
    Shot 'C:\px-signup\p1.png'
    Click $h 958 284 2
    TypeText $env:PS_TEST_USER
    Shot 'C:\px-signup\p2.png'
    Click $h 958 360 2
    TypeText $env:PS_TEST_PW
    Shot 'C:\px-signup\p3.png'
    Click $h 1180 214 1
    Start-Sleep -Milliseconds 2000
    Shot 'C:\px-signup\p4.png'
    Click $h 1080 504 1
    for ($i = 0; $i -lt 11; $i++) { Key ([byte]0x28) }
    Start-Sleep -Milliseconds 600
    Shot 'C:\px-signup\p5.png'
    for ($i = 0; $i -lt 4; $i++) { Key ([byte]0x09) }
    Key ([byte]0x0D)
    Start-Sleep -Milliseconds 1500
    Shot 'C:\px-signup\p6.png'
    Click $h 958 544 1
    Start-Sleep -Milliseconds 6000
    Shot 'C:\px-signup\p7.png'
    $lines += "flow_done"
    $log = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\logs') -Filter '*_last.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $lines += (Get-Content $log.FullName -Tail 500 -ErrorAction SilentlyContinue | Select-String -Pattern 'signup|captcha|challenge|Birthday|403|429|Error \[' | Select-Object -Last 10 | ForEach-Object { $_.Line })
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
