$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class TB {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern void SwitchToThisWindow(IntPtr h, bool alt);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, IntPtr extra);
  [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint act, uint p, IntPtr v, uint winini);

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
$out = 'C:\px-signup\tab.txt'
$lines = @()
try {
    [void][TB]::SystemParametersInfo(0x2003, 0, [IntPtr]::Zero, 2)
    $script:hwnd = [IntPtr]::Zero
    $cb = [TB+EnumProc]{
        param($w, $l)
        $sb = New-Object System.Text.StringBuilder 256
        [TB]::GetClassName($w, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $w; return $false }
        return $true
    }
    [TB]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
    $h = $script:hwnd
    if ([TB]::IsIconic($h)) { [TB]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 800 }
    [TB]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    for ($i = 0; $i -lt 5; $i++) { if ([TB]::GetForegroundWindow() -eq $h) { break }; [TB]::SwitchToThisWindow($h, $true); Start-Sleep -Milliseconds 300 }
    $lines += "fg_ok=" + ([TB]::GetForegroundWindow() -eq $h)
    Start-Sleep -Milliseconds 400
    # Shift+Tab once
    [TB]::keybd_event(0x10, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 50
    [TB]::keybd_event(0x09, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 60
    [TB]::keybd_event(0x09, 0, 2, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 50
    [TB]::keybd_event(0x10, 0, 2, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 500
    [TB]::UniChar('Z')
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\z1.png'
    $lines += "shift_tab_Z"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
