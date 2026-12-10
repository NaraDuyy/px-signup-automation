$log = 'C:\px-signup\e4.txt'
"start " + (Get-Date -Format 'HH:mm:ss') | Out-File $log -Encoding ascii
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W5 {
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ScreenToClient(IntPtr h, ref POINT p);
  [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(POINT p);
  public struct POINT { public int X, Y; }
}
"@
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
"hwnd=" + $p.MainWindowHandle | Out-File $log -Append -Encoding ascii
[W5]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep -Milliseconds 800
$pt = New-Object W5+POINT
$pt.X = 638; $pt.Y = 584
$hit = [W5]::WindowFromPoint($pt)
"window_from_point=" + $hit + " same_as_app=" + ($hit -eq $p.MainWindowHandle) | Out-File $log -Append -Encoding ascii
[W5]::ScreenToClient($p.MainWindowHandle, [ref]$pt) | Out-Null
"client_pt=" + $pt.X + "," + $pt.Y | Out-File $log -Append -Encoding ascii
$l = [IntPtr](($pt.Y -shl 16) -bor ($pt.X -band 0xFFFF))
[W5]::PostMessage($p.MainWindowHandle, 0x0200, [IntPtr]::Zero, $l) | Out-Null
Start-Sleep -Milliseconds 120
[W5]::PostMessage($p.MainWindowHandle, 0x0201, [IntPtr]1, $l) | Out-Null
Start-Sleep -Milliseconds 120
[W5]::PostMessage($p.MainWindowHandle, 0x0202, [IntPtr]::Zero, $l) | Out-Null
"posted" | Out-File $log -Append -Encoding ascii
Start-Sleep -Seconds 7
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\e4.png')
$g.Dispose(); $b.Dispose()
"shot=ok" | Out-File $log -Append -Encoding ascii
