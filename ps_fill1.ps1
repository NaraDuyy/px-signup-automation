$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WF {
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
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, IntPtr extra);
  [DllImport("user32.dll")] public static extern short VkKeyScan(char ch);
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
function Click([int]$x, [int]$y) {
  [WF]::SetCursorPos($x - 40, $y) | Out-Null
  Start-Sleep -Milliseconds 250
  [WF]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 400
  [WF]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 120
  [WF]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 700
}
function TypeText([string]$s) {
  foreach ($ch in $s.ToCharArray()) {
    $scan = [WF]::VkKeyScan($ch)
    $vk = $scan -band 0xFF
    $shift = ($scan -shr 8) -band 0x01
    if ($shift -eq 1) { [WF]::keybd_event(0x10, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 25 }
    [WF]::keybd_event([byte]$vk, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 35
    [WF]::keybd_event([byte]$vk, 0, 2, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 45
    if ($shift -eq 1) { [WF]::keybd_event(0x10, 0, 2, [IntPtr]::Zero); Start-Sleep -Milliseconds 25 }
  }
}
$out = 'C:\px-signup\fill1.txt'
$lines = @()
$script:hwnd = [IntPtr]::Zero
$cb = [WF+EnumProc]{
    param($h, $l)
    if (-not [WF]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WF]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[WF]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
[WF]::ShowWindow($h, 3) | Out-Null
[WF]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
$fg = [WF]::GetForegroundWindow()
$fpid = 0
$ftid = [WF]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WF]::GetCurrentThreadId()
[WF]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WF]::BringWindowToTop($h) | Out-Null
[WF]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 250
[WF]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 900
$lines += "fg_ok=" + ([WF]::GetForegroundWindow() -eq $h)
# Date field -> try typing an ISO-ish date straight in
Click 962 212
TypeText '01/01/2012'
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\f_a.png'
# Username
Click 962 287
TypeText 'DuyProbe7741'
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\f_b.png'
# Password
Click 962 362
TypeText 'Xk9mQ2vT7p'
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\f_c.png'
$lines += "filled"
$lines | Out-File $out -Encoding ascii
