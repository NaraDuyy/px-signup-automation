$out = 'C:\px-signup\wheel.txt'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WH2 {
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
$script:hwnd = [IntPtr]::Zero
$cb = [WH2+EnumProc]{
    param($h, $l)
    if (-not [WH2]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WH2]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[WH2]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
[WH2]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
$fg = [WH2]::GetForegroundWindow()
if ($fg -ne $h) {
  $p = 0
  $ftid = [WH2]::GetWindowThreadProcessId($fg, [ref]$p)
  $mtid = [WH2]::GetCurrentThreadId()
  [WH2]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
  [WH2]::BringWindowToTop($h) | Out-Null
  [WH2]::SetForegroundWindow($h) | Out-Null
  Start-Sleep -Milliseconds 200
  [WH2]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
}
Start-Sleep -Milliseconds 600
# hover the year column of the Birthday wheel (rightmost)
[WH2]::SetCursorPos(1072, 480) | Out-Null
Start-Sleep -Milliseconds 300
[WH2]::SetCursorPos(1072, 502) | Out-Null
Start-Sleep -Milliseconds 800
for ($i = 0; $i -lt 9; $i++) {
  [WH2]::mouse_event(0x0800, 0, 0, [uint32](-120), [IntPtr]::Zero)
  Start-Sleep -Milliseconds 260
}
Start-Sleep -Milliseconds 1200
Shot 'C:\px-signup\w1.png'
"wheel9 done" | Out-File $out -Encoding ascii
