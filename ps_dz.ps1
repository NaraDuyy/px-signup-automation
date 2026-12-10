$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class DZ {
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
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R3 r);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [StructLayout(LayoutKind.Sequential)] public struct R3 { public int L, T, R, B; }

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
$out = 'C:\px-signup\dz.txt'
$lines = @()
try {
    $script:hwnd = [IntPtr]::Zero
    $all = @()
    $cb = [DZ+EnumProc]{
        param($h, $l)
        if (-not [DZ]::IsWindowVisible($h)) { return $true }
        $sb = New-Object System.Text.StringBuilder 256
        [DZ]::GetClassName($h, $sb, 256) | Out-Null
        $p = 0
        [DZ]::GetWindowThreadProcessId($h, [ref]$p) | Out-Null
        $r = New-Object DZ+R3
        [DZ]::GetWindowRect($h, [ref]$r) | Out-Null
        $script:all += ("cls=" + $sb.ToString() + " pid=" + $p + " rect=" + $r.L + "," + $r.T + "," + $r.R + "," + $r.B)
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h }
        return $true
    }
    [DZ]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $lines += $all
    $h = $script:hwnd
    $lines += "hwnd=$h proc_alive=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count
    $lines += "fg_before=" + [DZ]::GetForegroundWindow()
    if ([DZ]::IsIconic($h)) { [DZ]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 800 }
    [DZ]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    $fg = [DZ]::GetForegroundWindow()
    $p = 0
    $ftid = [DZ]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [DZ]::GetCurrentThreadId()
    [DZ]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [DZ]::BringWindowToTop($h) | Out-Null
    [DZ]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 400
    [DZ]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    $lines += "fg_after=" + [DZ]::GetForegroundWindow()
    Start-Sleep -Milliseconds 500
    [DZ]::SetCursorPos(958, 284) | Out-Null
    Start-Sleep -Milliseconds 400
    [DZ]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 100
    [DZ]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 900
    [DZ]::UniChar('Z')
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\dz1.png'
    $lines += "typed_Z"
    $log = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\logs') -Filter '*_last.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $lines += "log_age_min=" + [math]::Round(((Get-Date) - $log.LastWriteTime).TotalMinutes, 1)
    $lines += (Get-Content $log.FullName -Tail 60 -ErrorAction SilentlyContinue | Select-String -Pattern 'HttpError|error|Error|render|device' | Select-Object -Last 5 | ForEach-Object { $_.Line })
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
