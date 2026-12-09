$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\clean11.txt'
$lines = @()
$stray = Get-Process cmd, powershell, conhost, WindowsTerminal -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
$lines += "stray_windows=" + @($stray).Count
$lines += ($stray | ForEach-Object { "  " + $_.ProcessName + " pid=" + $_.Id + " title=" + $_.MainWindowTitle })
$stray | Stop-Process -Force
Start-Sleep -Seconds 3
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WV {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
}
"@
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path)
  $g.Dispose(); $b.Dispose()
}
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
$app = $p.MainWindowHandle
$lines += "app_hwnd=" + $app
[WV]::ShowWindow($app, 3) | Out-Null
Start-Sleep -Seconds 2
$fg = [WV]::GetForegroundWindow()
$fpid = 0
$ftid = [WV]::GetWindowThreadProcessId($fg, [ref]$fpid)
$mtid = [WV]::GetCurrentThreadId()
[WV]::AttachThreadInput($mtid, $ftid, $true) | Out-Null
[WV]::BringWindowToTop($app) | Out-Null
[WV]::SetForegroundWindow($app) | Out-Null
Start-Sleep -Milliseconds 300
[WV]::AttachThreadInput($mtid, $ftid, $false) | Out-Null
Start-Sleep -Seconds 2
Shot 'C:\px-signup\p_clean.png'
[WV]::SetCursorPos(960, 484) | Out-Null
Start-Sleep -Milliseconds 700
[WV]::mouse_event(0x0002, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Milliseconds 380
[WV]::mouse_event(0x0004, 0, 0, 0, [IntPtr]::Zero)
Start-Sleep -Seconds 8
Shot 'C:\px-signup\p_form11.png'
$lines | Out-File $out -Encoding ascii
