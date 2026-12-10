$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WM {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
  [DllImport("user32.dll")] public static extern IntPtr SendMessageTimeout(IntPtr h, uint msg, IntPtr w, IntPtr l, uint flags, uint timeout, out IntPtr res);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  public struct RECT { public int L, T, R, B; }
  public struct POINT { public int X, Y; }
}
"@
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path)
  $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\wm.txt'
$lines = @()
$hwnd = [IntPtr]::Zero
$cb = [WM+EnumProc]{
    param($h, $l)
    if (-not [WM]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [WM]::GetClassName($h, $sb, 256) | Out-Null
    if ($sb.ToString() -eq 'WINDOWSCLIENT') { $script:hwnd = $h; return $false }
    return $true
}
[WM]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
$lines += "hwnd=" + $hwnd
if ($hwnd -eq [IntPtr]::Zero) { $lines += "no WINDOWSCLIENT"; $lines | Out-File $out -Encoding ascii; exit }
$cr = New-Object WM+RECT
[WM]::GetClientRect($hwnd, [ref]$cr) | Out-Null
$pt = New-Object WM+POINT
$pt.X = 0; $pt.Y = 0
[WM]::ClientToScreen($hwnd, [ref]$pt) | Out-Null
$wr = New-Object WM+RECT
[WM]::GetWindowRect($hwnd, [ref]$wr) | Out-Null
$lines += "client=" + $cr.R + "x" + $cr.B + " origin=" + $pt.X + "," + $pt.Y + " rect=" + $wr.L + "," + $wr.T + "," + $wr.R + "," + $wr.B
Shot 'C:\px-signup\p_wm0.png'
# screen target -> client coords
$tx = 960 - $pt.X
$ty = 464 - $pt.Y
$lines += "target_client=" + $tx + "," + $ty
$lp = [IntPtr](($ty -shl 16) -bor ($tx -band 0xFFFF))
$res = [IntPtr]::Zero
[WM]::SendMessageTimeout($hwnd, 0x0200, [IntPtr]::Zero, $lp, 2, 2000, [ref]$res) | Out-Null
Start-Sleep -Milliseconds 200
[WM]::SendMessageTimeout($hwnd, 0x0201, [IntPtr]1, $lp, 2, 2000, [ref]$res) | Out-Null
Start-Sleep -Milliseconds 140
[WM]::SendMessageTimeout($hwnd, 0x0202, [IntPtr]::Zero, $lp, 2, 2000, [ref]$res) | Out-Null
Start-Sleep -Seconds 4
Shot 'C:\px-signup\p_wm1.png'
$lines += "sent"
$lines | Out-File $out -Encoding ascii
