$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class SB {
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
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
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
    if ([SB]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [SB]::GetForegroundWindow()
    $p = 0
    $ftid = [SB]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [SB]::GetCurrentThreadId()
    [SB]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [SB]::BringWindowToTop($h) | Out-Null
    [SB]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 150
    [SB]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 300
  }
  return ([SB]::GetForegroundWindow() -eq $h)
}
function Click([IntPtr]$h, [int]$x, [int]$y, [int]$n = 1) {
  [SB]::SetCursorPos($x - 20, $y - 10) | Out-Null
  Start-Sleep -Milliseconds 150
  [SB]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 250
  [void](FocusApp $h)
  for ($i = 0; $i -lt $n; $i++) {
    [SB]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 70
    [SB]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 120
  }
  Start-Sleep -Milliseconds 800
}
$out = 'C:\px-signup\submit.txt'
$lines = @()
try {
    $script:hwnd = [IntPtr]::Zero
    $cb = [SB+EnumProc]{
        param($h, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [SB]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
        return $true
    }
    [SB]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([SB]::IsIconic($h)) { [SB]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 700 }
    [SB]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    Start-Sleep -Milliseconds 400
    [void](FocusApp $h)
    Click $h 958 607 2
    Start-Sleep -Milliseconds 1500
    Shot 'C:\px-signup\c1.png'
    Click $h 958 544 1
    Start-Sleep -Milliseconds 5000
    Shot 'C:\px-signup\c2.png'
    $lines += "hwnd=$h submitted"
    $log = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\logs') -Filter '*_last.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $lines += "log=" + $log.Name
    $lines += (Get-Content $log.FullName -Tail 400 -ErrorAction SilentlyContinue | Select-String -Pattern 'signup|captcha|challenge|CreateAccount|Birthday|403|429|Error \[' | Select-Object -Last 14 | ForEach-Object { $_.Line })
    $lines += 'fwd_tail:'
    $lines += (Get-Content 'C:\px-signup\fwd3.log' -Tail 8 -ErrorAction SilentlyContinue)
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
