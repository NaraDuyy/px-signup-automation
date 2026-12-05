# Capture every visible WebView2 window on this host, plus a full-screen shot.
# WebView2 renders through DirectComposition, so PrintWindow often returns black;
# we try it, then fall back to cropping the real screen at the window's rect.
Add-Type -AssemblyName System.Drawing, System.Windows.Forms

Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class W {
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowTextLength(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
}
"@

$out = 'C:\px-signup\shots'
New-Item -ItemType Directory -Force -Path $out | Out-Null
Get-ChildItem $out -Filter *.png -ErrorAction SilentlyContinue | Remove-Item -Force

# full screen first
$b = [System.Windows.Forms.SystemInformation]::VirtualScreen
$full = New-Object System.Drawing.Bitmap($b.Width, $b.Height)
$g = [System.Drawing.Graphics]::FromImage($full)
$g.CopyFromScreen($b.Left, $b.Top, 0, 0, $full.Size)
$full.Save("$out\desktop.png", [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $full.Dispose()

$wins = New-Object System.Collections.ArrayList
$cb = [W+EnumProc]{
  param($h, $l)
  if ([W]::IsWindowVisible($h)) {
    $len = [W]::GetWindowTextLength($h)
    if ($len -gt 0) {
      $sb = New-Object System.Text.StringBuilder ($len + 2)
      [void][W]::GetWindowText($h, $sb, $sb.Capacity)
      $title = $sb.ToString()
      $pid2 = 0
      [void][W]::GetWindowThreadProcessId($h, [ref]$pid2)
      $p = Get-Process -Id $pid2 -ErrorAction SilentlyContinue
      if ($p -and $p.ProcessName -like '*webview*') {
        $r = New-Object W+RECT
        [void][W]::GetWindowRect($h, [ref]$r)
        [void]$wins.Add([pscustomobject]@{ H = $h; Title = $title; L = $r.L; T = $r.T; R = $r.R; B = $r.B })
      }
    }
  }
  return $true
}
[void][W]::EnumWindows($cb, [IntPtr]::Zero)

"webview windows: $($wins.Count)"
$i = 0
foreach ($w in $wins) {
  if ($i -ge 14) { break }
  $wdc = $w.R - $w.L; $hgt = $w.B - $w.T
  if ($wdc -lt 50 -or $hgt -lt 50) { continue }
  $i++
  $name = "win_{0:d2}" -f $i
  # 1) PrintWindow attempt
  $bmp = New-Object System.Drawing.Bitmap($wdc, $hgt)
  $gr = [System.Drawing.Graphics]::FromImage($bmp)
  $hdc = $gr.GetHdc()
  $okp = [W]::PrintWindow($w.H, $hdc, 2)
  $gr.ReleaseHdc($hdc); $gr.Dispose()
  $bmp.Save("$out\$name.png", [System.Drawing.Imaging.ImageFormat]::Png)
  # crude blackness check
  $px = $bmp.GetPixel([int]($wdc/2), [int]($hgt/2))
  $dark = ($px.R + $px.G + $px.B) -lt 24
  $bmp.Dispose()
  # 2) fallback: crop from the real screen
  if ($dark) {
    $crop = New-Object System.Drawing.Bitmap($wdc, $hgt)
    $cg = [System.Drawing.Graphics]::FromImage($crop)
    $cg.CopyFromScreen($w.L, $w.T, 0, 0, $crop.Size)
    $crop.Save("$out\$name.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $cg.Dispose(); $crop.Dispose()
  }
  "{0} {1}x{2} at {3},{4} printwindow={5} screen_crop={6} | {7}" -f $name, $wdc, $hgt, $w.L, $w.T, $okp, $dark, $w.Title
}
