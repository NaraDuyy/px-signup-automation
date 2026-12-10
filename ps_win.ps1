$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WW {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
}
"@
$out = 'C:\px-signup\win.txt'
$lines = @()
$procs = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue
foreach ($p in $procs) {
    $lines += ("PROC pid=" + $p.Id + " start=" + $p.StartTime.ToString('HH:mm:ss') + " mem=" + [int]($p.WorkingSet64 / 1MB) + "MB")
}
$lines += "windows:"
$cb = [WW+EnumProc]{
    param($h, $l)
    $wp = 0
    [WW]::GetWindowThreadProcessId($h, [ref]$wp) | Out-Null
    $sb = New-Object System.Text.StringBuilder 256
    [WW]::GetClassName($h, $sb, 256) | Out-Null
    $cls = $sb.ToString()
    $tb = New-Object System.Text.StringBuilder 256
    [WW]::GetWindowText($h, $tb, 256) | Out-Null
    $r = New-Object WW+RECT
    [WW]::GetWindowRect($h, [ref]$r) | Out-Null
    $vis = [WW]::IsWindowVisible($h)
    $name = (Get-Process -Id $wp -ErrorAction SilentlyContinue).ProcessName
    if ($name -eq 'RobloxPlayerBeta' -or $cls -eq 'WINDOWSCLIENT') {
        $script:lines += ("  hwnd=" + $h + " pid=" + $wp + " vis=" + $vis + " cls=" + $cls + " title='" + $tb.ToString() + "' rect=" + $r.L + "," + $r.T + "," + $r.R + "," + $r.B)
    }
    return $true
}
[WW]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$lines += "fg=" + [WW]::GetForegroundWindow()
# park the cursor on the landing button and let hover settle
[WW]::SetCursorPos(950, 466) | Out-Null
Start-Sleep -Milliseconds 300
[WW]::SetCursorPos(960, 466) | Out-Null
Start-Sleep -Milliseconds 1200
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\hov.png')
$g.Dispose(); $b.Dispose()
$lines | Out-File $out -Encoding ascii
