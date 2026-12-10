$out = 'C:\px-signup\fg.txt'
$lines = @()
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class FG {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr h, uint cmd);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
}
"@
function Describe([IntPtr]$h) {
    if ($h -eq [IntPtr]::Zero) { return 'zero' }
    $p = 0
    [FG]::GetWindowThreadProcessId($h, [ref]$p) | Out-Null
    $sb = New-Object System.Text.StringBuilder 256
    [FG]::GetClassName($h, $sb, 256) | Out-Null
    $tb = New-Object System.Text.StringBuilder 256
    [FG]::GetWindowText($h, $tb, 256) | Out-Null
    $nm = (Get-Process -Id $p -ErrorAction SilentlyContinue).ProcessName
    return ("hwnd=" + $h + " pid=" + $p + " proc=" + $nm + " cls=" + $sb.ToString() + " title='" + $tb.ToString() + "'")
}
$script:hwnd = [IntPtr]::Zero
$cb = [FG+EnumProc]{
    param($h, $l)
    if (-not [FG]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [FG]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[FG]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$h = $script:hwnd
$lines += "target " + (Describe $h)
for ($i = 1; $i -le 6; $i++) {
    $fg = [FG]::GetForegroundWindow()
    $lines += ("iter" + $i + " before: " + (Describe $fg))
    $fpid = 0
    $ftid = [FG]::GetWindowThreadProcessId($fg, [ref]$fpid)
    $mtid = [FG]::GetCurrentThreadId()
    [FG]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
    [FG]::BringWindowToTop($h) | Out-Null
    $ok = [FG]::SetForegroundWindow($h)
    [FG]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
    Start-Sleep -Milliseconds 200
    $lines += ("iter" + $i + " set=" + $ok + " after200ms: " + (Describe ([FG]::GetForegroundWindow())))
    Start-Sleep -Milliseconds 900
    $lines += ("iter" + $i + " after1100ms: " + (Describe ([FG]::GetForegroundWindow())))
}
# what sits directly above the target in z-order
$above = [FG]::GetWindow($h, 3)
$lines += "zorder_above " + (Describe $above)
$lines | Out-File $out -Encoding ascii
