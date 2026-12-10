$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class HD {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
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
function HideConsoles {
  $script:n = 0
  $cb = [HD+EnumProc]{
      param($w, $l)
      if (-not [HD]::IsWindowVisible($w)) { return $true }
      $sb = New-Object System.Text.StringBuilder 256
      [HD]::GetClassName($w, $sb, 256) | Out-Null
      $cls = $sb.ToString()
      if ($cls -eq 'ConsoleWindowClass' -or $cls -eq 'CASCADIA_HOSTING_WINDOW_CLASS' -or $cls -eq 'PseudoConsoleWindow') {
          [HD]::ShowWindow($w, 0) | Out-Null
          $script:n++
      }
      return $true
  }
  [HD]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
  return $script:n
}
function RawClick([int]$x, [int]$y) {
  [HD]::SetCursorPos($x - 16, $y - 8) | Out-Null
  Start-Sleep -Milliseconds 200
  [HD]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 350
  [HD]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 95
  [HD]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
$out = 'C:\px-signup\hid.txt'
$lines = @()
try {
    [void][HD]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    $script:hwnd = [IntPtr]::Zero
    $cb = [HD+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [HD]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [HD]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    $lines += "hidden=" + (HideConsoles)
    Start-Sleep -Milliseconds 900
    if ([HD]::IsIconic($h)) { [HD]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 900 }
    [HD]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    $lines += "fg1=" + [HD]::GetForegroundWindow()
    $fgok = $false
    for ($i = 0; $i -lt 5; $i++) {
        if ([HD]::GetForegroundWindow() -eq $h) { $fgok = $true; break }
        [HD]::SwitchToThisWindow($h, $true)
        Start-Sleep -Milliseconds 300
    }
    $lines += "hwnd=$h fg_ok=" + $fgok + " fg=" + [HD]::GetForegroundWindow()
    Start-Sleep -Milliseconds 700
    RawClick 958 284
    foreach ($ch in ($env:PS_TEST_USER).ToCharArray()) { [HD]::UniChar($ch); Start-Sleep -Milliseconds 60 }
    Start-Sleep -Milliseconds 500
    Shot 'C:\px-signup\x1.png'
    RawClick 958 360
    foreach ($ch in ($env:PS_TEST_PW).ToCharArray()) { [HD]::UniChar($ch); Start-Sleep -Milliseconds 60 }
    Start-Sleep -Milliseconds 500
    Shot 'C:\px-signup\x2.png'
    $lines += "done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
