$ErrorActionPreference = 'Continue'
$log = 'C:\px-signup\hold_mouse.log'
function L($m) { Add-Content -Path $log -Value ((Get-Date).ToString('HH:mm:ss') + " " + $m) }
Set-Content -Path $log -Value "start"
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W2 {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, int e);
  public struct RECT { public int Left, Top, Right, Bottom; }
  public struct POINT { public int X, Y; }
}
"@
$cands = Get-Process dnplayer,Ld9BoxHeadless -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
L ("cands=" + ($cands | Measure-Object).Count)
foreach ($c in $cands) {
    $r = New-Object W2+RECT
    [W2]::GetWindowRect($c.MainWindowHandle, [ref]$r) | Out-Null
    L ("pid=" + $c.Id + " title=[" + $c.MainWindowTitle + "] rect=" + $r.Left + "," + $r.Top + "," + $r.Right + "," + $r.Bottom)
}
$w = $cands | Where-Object { $_.MainWindowTitle -eq 'rb1' } | Select-Object -First 1
if (-not $w) { $w = $cands | Sort-Object { $_.MainWindowHandle } | Select-Object -Last 1 }
if (-not $w) { L "no window"; exit 1 }
$h = $w.MainWindowHandle
[W2]::ShowWindow($h, 9) | Out-Null
[W2]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Seconds 2
$c2 = New-Object W2+RECT
[W2]::GetClientRect($h, [ref]$c2) | Out-Null
$pt = New-Object W2+POINT
$pt.X = 0; $pt.Y = 0
[W2]::ClientToScreen($h, [ref]$pt) | Out-Null
$cw = $c2.Right - $c2.Left
$ch = $c2.Bottom - $c2.Top
L ("client=" + $cw + "x" + $ch + " origin=" + $pt.X + "," + $pt.Y)
$fx = 360.0 / 720.0
$fy = 229.0 / 1280.0
$tx = [int]($pt.X + $cw * $fx)
$ty = [int]($pt.Y + $ch * $fy)
L ("target_screen=" + $tx + "," + $ty)
[W2]::SetCursorPos($tx, $ty) | Out-Null
Start-Sleep -Milliseconds 400
[W2]::mouse_event(0x0002, 0, 0, 0, 0)
L "mouse_down"
Start-Sleep -Milliseconds 6200
$bmp = New-Object System.Drawing.Bitmap ([System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width), ([System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Height)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen(0, 0, 0, 0, $bmp.Size)
$bmp.Save('C:\px-signup\hold_desk.png', [System.Drawing.Imaging.ImageFormat]::Png)
[W2]::mouse_event(0x0004, 0, 0, 0, 0)
L "mouse_up"
Start-Sleep -Seconds 3
L "done"
