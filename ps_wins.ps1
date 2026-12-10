$out = 'C:\px-signup\wins.txt'
$lines = @()
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WL {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
}
"@
$target = (Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Sort-Object StartTime -Descending | Select-Object -First 1).Id
if (-not $target) { "no roblox process" | Out-File 'C:\px-signup\wins.txt' -Encoding ascii; exit }
$cb = [WL+EnumProc]{
    param($h, $l)
    $p = 0
    [WL]::GetWindowThreadProcessId($h, [ref]$p) | Out-Null
    if ($p -eq $script:target) {
        $sb = New-Object System.Text.StringBuilder 256
        [WL]::GetClassName($h, $sb, 256) | Out-Null
        $tb = New-Object System.Text.StringBuilder 256
        [WL]::GetWindowText($h, $tb, 256) | Out-Null
        $r = New-Object WL+RECT
        [WL]::GetWindowRect($h, [ref]$r) | Out-Null
        $script:lines += ("hwnd=" + $h + " cls=" + $sb.ToString() + " title='" + $tb.ToString() + "' vis=" + [WL]::IsWindowVisible($h) + " icon=" + [WL]::IsIconic($h) + " zoom=" + [WL]::IsZoomed($h) + " rect=" + $r.L + "," + $r.T + "," + $r.R + "," + $r.B)
    }
    return $true
}
$script:target = $target
$script:lines = $lines
[WL]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$lines = $script:lines
# restore the main window and bring it forward
$main = [IntPtr]::Zero
$cb2 = [WL+EnumProc]{
    param($h, $l)
    $p = 0
    [WL]::GetWindowThreadProcessId($h, [ref]$p) | Out-Null
    if ($p -eq $script:target) {
        $sb = New-Object System.Text.StringBuilder 256
        [WL]::GetClassName($h, $sb, 256) | Out-Null
        if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:main = $h; return $false }
    }
    return $true
}
[WL]::EnumWindows($cb2, [IntPtr]::Zero) | Out-Null
$lines += "main=$($script:main)"
if ($script:main -ne [IntPtr]::Zero) {
    [WL]::ShowWindow($script:main, 5) | Out-Null
    Start-Sleep -Milliseconds 400
    [WL]::ShowWindow($script:main, 3) | Out-Null
    [WL]::SetWindowPos($script:main, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
    [WL]::SetForegroundWindow($script:main) | Out-Null
    Start-Sleep -Milliseconds 800
    $r = New-Object WL+RECT
    [WL]::GetWindowRect($script:main, [ref]$r) | Out-Null
    $lines += "after_show vis=" + [WL]::IsWindowVisible($script:main) + " icon=" + [WL]::IsIconic($script:main) + " zoom=" + [WL]::IsZoomed($script:main) + " rect=" + $r.L + "," + $r.T + "," + $r.R + "," + $r.B
    Add-Type -AssemblyName System.Drawing
    $b = New-Object Drawing.Bitmap 1920, 1080
    $g = [Drawing.Graphics]::FromImage($b)
    $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
    $b.Save('C:\px-signup\r0.png')
    $g.Dispose(); $b.Dispose()
    $lines += "shot=r0.png"
}
$lines | Out-File $out -Encoding ascii
