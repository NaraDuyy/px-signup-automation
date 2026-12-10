$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class SV {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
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
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out SV_RECT r);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [StructLayout(LayoutKind.Sequential)] public struct SV_RECT { public int L, T, R, B; }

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
function FindWin {
  $script:found = @()
  $cb = [SV+EnumProc]{
      param($w, $l)
      $sb = New-Object System.Text.StringBuilder 256
      [SV]::GetClassName($w, $sb, 256) | Out-Null
      if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:found += $w }
      return $true
  }
  [SV]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:found
}
function FocusApp([IntPtr]$h) {
  for ($i = 0; $i -lt 10; $i++) {
    if ([SV]::GetForegroundWindow() -eq $h) { return $true }
    $fg = [SV]::GetForegroundWindow()
    $p = 0
    $ftid = [SV]::GetWindowThreadProcessId($fg, [ref]$p)
    $mtid = [SV]::GetCurrentThreadId()
    [SV]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [SV]::BringWindowToTop($h) | Out-Null
    [SV]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 150
    [SV]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 300
  }
  return ([SV]::GetForegroundWindow() -eq $h)
}
$out = 'C:\px-signup\sv.txt'
$lines = @()
try {
    $wins = FindWin
    $lines += "ws_count=" + $wins.Count
    $h = [IntPtr]::Zero
    foreach ($w in $wins) {
        $r = New-Object SV+SV_RECT
        [SV]::GetWindowRect($w, [ref]$r) | Out-Null
        $lines += ("cand hwnd=" + $w + " visible=" + [SV]::IsWindowVisible($w) + " iconic=" + [SV]::IsIconic($w) + " rect=" + $r.L + "," + $r.T + "," + $r.R + "," + $r.B)
        if ($h -eq [IntPtr]::Zero) { $h = $w }
    }
    if ($h -ne [IntPtr]::Zero) {
        [SV]::ShowWindow($h, 5) | Out-Null
        Start-Sleep -Milliseconds 400
        if ([SV]::IsIconic($h)) { [SV]::ShowWindow($h, 9) | Out-Null }
        [SV]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
        Start-Sleep -Milliseconds 600
        $lines += "after_show visible=" + [SV]::IsWindowVisible($h) + " fg_ok=" + (FocusApp $h)
        Start-Sleep -Milliseconds 800
        [SV]::SetCursorPos(958, 284) | Out-Null
        Start-Sleep -Milliseconds 350
        [void](FocusApp $h)
        [SV]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
        Start-Sleep -Milliseconds 90
        [SV]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
        Start-Sleep -Milliseconds 900
        foreach ($ch in ($env:PS_TEST_USER).ToCharArray()) { [SV]::UniChar($ch); Start-Sleep -Milliseconds 60 }
        Start-Sleep -Milliseconds 600
        Shot 'C:\px-signup\v1.png'
        $lines += "typed"
    }
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
