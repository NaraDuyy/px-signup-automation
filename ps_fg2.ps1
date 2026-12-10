$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class FG {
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
  [DllImport("user32.dll")] public static extern IntPtr GetFocus();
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
$out = 'C:\px-signup\fg2.txt'
$lines = @()
try {
    # kill the foreground lock permanently for this session
    [void][FG]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    $script:hwnd = [IntPtr]::Zero
    $cb = [FG+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [FG]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [FG]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([FG]::IsIconic($h)) { [FG]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 800 }
    [FG]::ShowWindow($h, 5) | Out-Null
    [FG]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    $lines += "fg_before=" + [FG]::GetForegroundWindow()
    $ok = $false
    for ($i = 0; $i -lt 6; $i++) {
        [FG]::SwitchToThisWindow($h, $true)
        Start-Sleep -Milliseconds 250
        [FG]::SetForegroundWindow($h) | Out-Null
        Start-Sleep -Milliseconds 250
        if ([FG]::GetForegroundWindow() -eq $h) { $ok = $true; break }
        $fg = [FG]::GetForegroundWindow()
        $p = 0
        $ftid = [FG]::GetWindowThreadProcessId($fg, [ref]$p)
        $mtid = [FG]::GetCurrentThreadId()
        [FG]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
        [FG]::BringWindowToTop($h) | Out-Null
        [FG]::SetForegroundWindow($h) | Out-Null
        Start-Sleep -Milliseconds 200
        [FG]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
        Start-Sleep -Milliseconds 250
        if ([FG]::GetForegroundWindow() -eq $h) { $ok = $true; break }
    }
    $lines += "fg_after=" + [FG]::GetForegroundWindow() + " ok=" + $ok
    Start-Sleep -Milliseconds 600
    [FG]::SetCursorPos(942, 457) | Out-Null
    Start-Sleep -Milliseconds 300
    [FG]::SetCursorPos(960, 466) | Out-Null
    Start-Sleep -Milliseconds 400
    [FG]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 90
    [FG]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 2200
    Shot 'C:\px-signup\gf1.png'
    $lines += "after_click_fg=" + [FG]::GetForegroundWindow()
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
