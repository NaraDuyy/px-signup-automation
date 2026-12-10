$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WEsc {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, IntPtr extra);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
}
"@
$script:hwnd = [IntPtr]::Zero
$cb = [WEsc+EnumProc]{ param($h, $l)
  if (-not [WEsc]::IsWindowVisible($h)) { return $true }
  $sb = New-Object System.Text.StringBuilder 256
  [WEsc]::GetClassName($h, $sb, 256) | Out-Null
  if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
  return $true
}
[WEsc]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
[WEsc]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
$fg = [WEsc]::GetForegroundWindow()
$fpid = 0
$ftid = [WEsc]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WEsc]::GetCurrentThreadId()
[WEsc]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WEsc]::BringWindowToTop($h) | Out-Null
[WEsc]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Milliseconds 300
[WEsc]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Milliseconds 600
[WEsc]::keybd_event(0x1B, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 120
[WEsc]::keybd_event(0x1B, 0, 2, [IntPtr]::Zero)
Start-Sleep -Seconds 2
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\esc.png')
$g.Dispose(); $b.Dispose()
"esc_sent" | Out-File 'C:\px-signup\esc.txt' -Encoding ascii
