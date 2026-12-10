$out = 'C:\px-signup\pickwin.txt'
$lines = @()
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class PW {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(POINT p);
  [DllImport("user32.dll")] public static extern IntPtr GetAncestor(IntPtr h, uint ga);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int idx);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
}
"@
function Describe([IntPtr]$h) {
    if ($h -eq [IntPtr]::Zero) { return 'zero' }
    $p = 0
    [PW]::GetWindowThreadProcessId($h, [ref]$p) | Out-Null
    $sb = New-Object System.Text.StringBuilder 256
    [PW]::GetClassName($h, $sb, 256) | Out-Null
    $tb = New-Object System.Text.StringBuilder 256
    [PW]::GetWindowText($h, $tb, 256) | Out-Null
    $nm = (Get-Process -Id $p -ErrorAction SilentlyContinue).ProcessName
    $r = New-Object PW+RECT
    [PW]::GetWindowRect($h, [ref]$r) | Out-Null
    $ex = [PW]::GetWindowLong($h, -20)
    $st = [PW]::GetWindowLong($h, -16)
    return ("hwnd=" + $h + " pid=" + $p + " proc=" + $nm + " cls=" + $sb.ToString() + " title='" + $tb.ToString() + "' en=" + [PW]::IsWindowEnabled($h) + " rect=" + $r.L + "," + $r.T + "," + $r.R + "," + $r.B + " ex=0x" + $ex.ToString('X8') + " st=0x" + $st.ToString('X8'))
}
$lines += "fg=" + (Describe ([PW]::GetForegroundWindow()))
foreach ($pt in @(@(960,608), @(1092,520), @(960,222))) {
    $q = New-Object PW+POINT
    $q.X = $pt[0]; $q.Y = $pt[1]
    $w = [PW]::WindowFromPoint($q)
    $lines += ("wfp " + $pt[0] + "," + $pt[1] + " -> " + (Describe $w))
    $anc = [PW]::GetAncestor($w, 2)
    if ($anc -ne $w) { $lines += ("  root -> " + (Describe $anc)) }
}
$lines | Out-File $out -Encoding ascii
