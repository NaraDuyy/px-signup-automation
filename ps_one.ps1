$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\one.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class ON {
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
function Find-Win {
  $script:hwnd = [IntPtr]::Zero
  $cb = [ON+EnumProc]{
      param($h, $l)
      if (-not [ON]::IsWindowVisible($h)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [ON]::GetClassName($h, $sb, 256) | Out-Null
      if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
      return $true
  }
  [ON]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:hwnd
}
function Focus-App([IntPtr]$h) {
  $fg = [ON]::GetForegroundWindow()
  if ($fg -ne $h) {
    $p = 0
    $ftid = [ON]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [ON]::GetCurrentThreadId()
    [ON]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [ON]::BringWindowToTop($h) | Out-Null
    [ON]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 180
    [ON]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  }
  Start-Sleep -Milliseconds 250
}
function Press([IntPtr]$h, [int]$x, [int]$y) {
  Focus-App $h
  [ON]::SetCursorPos($x - 8, $y - 4) | Out-Null
  Start-Sleep -Milliseconds 200
  [ON]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 350
  [ON]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 400
  [ON]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
function TypeUni([string]$s) {
  foreach ($ch in $s.ToCharArray()) { [ON]::UniChar($ch); Start-Sleep -Milliseconds 70 }
}
try {
    $code = (& curl.exe -s -o NUL -w '%{http_code}' --max-time 15 -x http://127.0.0.1:8888 https://www.roblox.com/) 2>$null
    $lines += "fwd_code=$code"
    if ($code -ne '200') {
        $fw = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'proxy_fwd' })
        foreach ($x in $fw) { Stop-Process -Id $x.ProcessId -Force }
        Start-Sleep -Seconds 2
        Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = 'cmd.exe /c ""C:\Program Files\Python313\python.exe" C:\px-signup\proxy_fwd.py > C:\px-signup\fwd.log 2>&1"' } | Out-Null
        Start-Sleep -Seconds 6
        $code = (& curl.exe -s -o NUL -w '%{http_code}' --max-time 15 -x http://127.0.0.1:8888 https://www.roblox.com/) 2>$null
        $lines += "fwd_restarted_code=$code"
    }
    Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 7
    $env:HTTP_PROXY = 'http://127.0.0.1:8888'
    $env:HTTPS_PROXY = 'http://127.0.0.1:8888'
    $env:http_proxy = 'http://127.0.0.1:8888'
    $env:https_proxy = 'http://127.0.0.1:8888'
    $exe = Join-Path $env:LOCALAPPDATA 'Roblox\Versions\version-2366ba214ec740ca\RobloxPlayerBeta.exe'
    $p = Start-Process -FilePath $exe -PassThru
    $lines += "pid=" + $p.Id
    Start-Sleep -Seconds 45
    $f = Get-ChildItem $env:LOCALAPPDATA\Roblox\logs\*.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $t = Get-Content $f.FullName -Tail 900
    $lines += "flags=" + @($t | Select-String -Pattern 'Successfully loaded flags').Count + " fail=" + @($t | Select-String -Pattern 'NetFail|ConnectFail').Count
    $h = [IntPtr]::Zero
    for ($i = 0; $i -lt 20; $i++) {
        $h = Find-Win
        if ($h -ne [IntPtr]::Zero) { break }
        Start-Sleep -Seconds 2
    }
    $lines += "hwnd=$h"
    [ON]::ShowWindow($h, 3) | Out-Null
    [ON]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    Start-Sleep -Seconds 2
    Focus-App $h
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\k0.png'
    $name = 'DuyApp' + (Get-Random -Minimum 10000 -Maximum 99999)
    $pass = 'Xk9mQ2vT7p'
    "name=$name pass=$pass" | Out-File 'C:\px-signup\cred4.txt' -Encoding ascii
    Press $h 960 466
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\k1.png'
    Press $h 960 212
    TypeUni '01/01/2012'
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\k2.png'
    Press $h 960 287
    TypeUni $name
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\k3.png'
    Press $h 960 362
    TypeUni $pass
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\k4.png'
    Press $h 960 541
    Start-Sleep -Seconds 9
    Shot 'C:\px-signup\k5.png'
    $lines += "flow_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
