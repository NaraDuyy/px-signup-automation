$out = 'C:\px-signup\dpi.txt'
$lines = @()
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class DP {
  [DllImport("user32.dll")] public static extern IntPtr GetDC(IntPtr h);
  [DllImport("gdi32.dll")] public static extern int GetDeviceCaps(IntPtr dc, int idx);
  [DllImport("user32.dll")] public static extern int GetSystemMetrics(int idx);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("shcore.dll")] public static extern int GetScaleFactorForDevice(int d);
  [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr h);
}
"@
$dc = [DP]::GetDC([IntPtr]::Zero)
$lines += "logpixelsx=" + [DP]::GetDeviceCaps($dc, 88)
$lines += "screen_metrics=" + [DP]::GetSystemMetrics(0) + "x" + [DP]::GetSystemMetrics(1)
$lines += "dpi_aware_try=" + [DP]::SetProcessDPIAware()
$lines += "screen_after=" + [DP]::GetSystemMetrics(0) + "x" + [DP]::GetSystemMetrics(1)
$lines += "logpixels_after=" + [DP]::GetDeviceCaps([DP]::GetDC([IntPtr]::Zero), 88)
$lines | Out-File $out -Encoding ascii
