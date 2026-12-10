$out = 'C:\px-signup\burst.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class BS {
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
function Focus-App([IntPtr]$h) {
  $fg = [BS]::GetForegroundWindow()
  $p = 0
  $ftid = [BS]::GetWindowThreadProcessId($fg, [ref]$p)
  $mtid = [BS]::GetCurrentThreadId()
  [BS]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
  [BS]::BringWindowToTop($h) | Out-Null
  [BS]::SetForegroundWindow($h) | Out-Null
  Start-Sleep -Milliseconds 200
  [BS]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
  Start-Sleep -Milliseconds 250
}
function Press([int]$x, [int]$y) {
  [BS]::SetCursorPos($x - 6, $y - 3) | Out-Null
  Start-Sleep -Milliseconds 180
  [BS]::SetCursorPos($x, $y) | Out-Null
  Start-Sleep -Milliseconds 350
  [BS]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 400
  [BS]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
  Start-Sleep -Milliseconds 900
}
$script:hwnd = [IntPtr]::Zero
$cb = [BS+EnumProc]{
    param($h, $l)
    if (-not [BS]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [BS]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[BS]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
[BS]::ShowWindow($h, 3) | Out-Null
[BS]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
Start-Sleep -Seconds 1
Focus-App $h
Press 960 6
Start-Sleep -Milliseconds 800
Press 960 466
Start-Sleep -Milliseconds 1200
Press 960 466
Start-Sleep -Seconds 3
Shot 'C:\px-signup\b1.png'
Press 960 528
Start-Sleep -Seconds 4
Shot 'C:\px-signup\b2.png'
"hwnd=$h done" | Out-File $out -Encoding ascii
