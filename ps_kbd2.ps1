$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WB {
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
function Key([int]$vk, [int]$holdMs) {
  [WB]::keybd_event([byte]$vk, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds $holdMs
  [WB]::keybd_event([byte]$vk, 0, 2, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 350
}
function TypeVK([string]$s) {
  foreach ($ch in $s.ToCharArray()) {
    $scan = [WB]::VkKeyScan($ch)
    $vk = $scan -band 0xFF
    $sh = ($scan -shr 8) -band 0x01
    if ($sh -eq 1) { [WB]::keybd_event(0x10, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 30 }
    [WB]::keybd_event([byte]$vk, 0, 0, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 40
    [WB]::keybd_event([byte]$vk, 0, 2, [IntPtr]::Zero)
    Start-Sleep -Milliseconds 60
    if ($sh -eq 1) { [WB]::keybd_event(0x10, 0, 2, [IntPtr]::Zero); Start-Sleep -Milliseconds 30 }
  }
}
$out = 'C:\px-signup\kbd2.txt'
$lines = @()
$script:hwnd = [IntPtr]::Zero
$cb = [WB+EnumProc]{
    param($h, $l)
    if (-not [WB]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WB]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[WB]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
[WB]::ShowWindow($h, 3) | Out-Null
[WB]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
$fg = [WB]::GetForegroundWindow()
$fpid = 0
$ftid = [WB]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WB]::GetCurrentThreadId()
[WB]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WB]::BringWindowToTop($h) | Out-Null
[WB]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 300
[WB]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 800
$lines += "fg_ok=" + ([WB]::GetForegroundWindow() -eq $h)
# focus is on the Birthday field -> move to Username and type
Key 9 60
Start-Sleep -Milliseconds 400
TypeVK 'Qw7zz9'
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\q1.png'
# next field -> Password
Key 9 60
Start-Sleep -Milliseconds 400
TypeVK 'Abcd1234ef'
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\q2.png'
$lines += "typed"
$lines | Out-File $out -Encoding ascii
