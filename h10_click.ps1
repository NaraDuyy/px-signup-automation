param(
  [int]$X = 0,
  [int]$Y = 0,
  [string]$Keys = '',
  [string]$Shot = '',
  [int]$WaitMs = 1200,
  [switch]$DblClick,
  [switch]$Front
)

$ErrorActionPreference = 'Continue'

$src = @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class INP {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, int e);
  [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint f, UIntPtr e);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc cb, IntPtr p);
  public delegate bool EnumWindowsProc(IntPtr h, IntPtr p);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
}
"@
Add-Type -TypeDefinition $src

if ($Front) {
  $target = [IntPtr]::Zero
  $cb = [INP+EnumWindowsProc]{
    param($h, $p)
    $c = New-Object System.Text.StringBuilder 256
    [void][INP]::GetClassName($h, $c, 256)
    if ($c.ToString() -eq 'WINDOWSCLIENT' -and [INP]::IsWindowVisible($h)) { $script:target = $h; return $false }
    return $true
  }
  [void][INP]::EnumWindows($cb, [IntPtr]::Zero)
  if ($target -ne [IntPtr]::Zero) {
    [void][INP]::ShowWindow($target, 9)
    [void][INP]::BringWindowToTop($target)
    [void][INP]::SetForegroundWindow($target)
    Start-Sleep -Milliseconds 900
  }
}

if ($X -gt 0 -or $Y -gt 0) {
  [void][INP]::SetCursorPos($X, $Y)
  Start-Sleep -Milliseconds 250
  [INP]::mouse_event(0x0002, 0, 0, 0, 0)
  Start-Sleep -Milliseconds 90
  [INP]::mouse_event(0x0004, 0, 0, 0, 0)
  if ($DblClick) {
    Start-Sleep -Milliseconds 90
    [INP]::mouse_event(0x0002, 0, 0, 0, 0)
    Start-Sleep -Milliseconds 90
    [INP]::mouse_event(0x0004, 0, 0, 0, 0)
  }
  Start-Sleep -Milliseconds $WaitMs
}

if ($Keys -ne '') {
  Add-Type -AssemblyName System.Windows.Forms
  [System.Windows.Forms.SendKeys]::SendWait($Keys)
  Start-Sleep -Milliseconds 600
}

if ($Shot -ne '') {
  Add-Type -AssemblyName System.Windows.Forms
  Add-Type -AssemblyName System.Drawing
  $b = New-Object System.Drawing.Bitmap 1920, 1080
  $g = [System.Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($Shot)
  $g.Dispose(); $b.Dispose()
}
