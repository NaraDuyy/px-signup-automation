$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W {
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
$procs = Get-Process | Where-Object { $_.MainWindowTitle -ne '' }
"--- windows ---"
$procs | ForEach-Object { "  pid=" + $_.Id + " sess=" + $_.SessionId + " [" + $_.MainWindowTitle + "] " + $_.ProcessName }
$ldp = $procs | Where-Object { $_.ProcessName -match 'dnplayer|Ld9BoxHeadless|LdVBox' -or $_.MainWindowTitle -match 'LDPlayer|Roblox' } | Select-Object -First 1
if ($ldp) {
  $h = $ldp.MainWindowHandle
  "target=" + $ldp.ProcessName + " hwnd=" + $h + " title=[" + $ldp.MainWindowTitle + "]"
  $r = New-Object W+RECT
  [W]::GetWindowRect($h, [ref]$r) | Out-Null
  "window_rect=" + $r.Left + "," + $r.Top + "," + $r.Right + "," + $r.Bottom + " size=" + ($r.Right-$r.Left) + "x" + ($r.Bottom-$r.Top)
  $c = New-Object W+RECT
  [W]::GetClientRect($h, [ref]$c) | Out-Null
  $pt = New-Object W+POINT
  $pt.X = 0; $pt.Y = 0
  [W]::ClientToScreen($h, [ref]$pt) | Out-Null
  "client_origin=" + $pt.X + "," + $pt.Y + " client_size=" + ($c.Right) + "x" + ($c.Bottom)
}
$bmp = New-Object System.Drawing.Bitmap ([System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width), ([System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Height)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen(0,0,0,0,$bmp.Size)
$bmp.Save('C:\px-signup\desk.png', [System.Drawing.Imaging.ImageFormat]::Png)
"desk_saved=" + (Get-Item 'C:\px-signup\desk.png').Length
