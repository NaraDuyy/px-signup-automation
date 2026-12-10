$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\tidy.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class TD {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
}
"@
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path)
  $g.Dispose(); $b.Dispose()
}
$keep = @(Get-Process -Id $PID).Id
$victims = @()
Get-Process python, pythonw, msedgewebview2, RobloxPlayerBeta, RobloxCrashHandler, RobloxPlayerLauncher -ErrorAction SilentlyContinue | ForEach-Object {
    if ($_.Id -ne $PID) { $victims += ($_.ProcessName + ":" + $_.Id) ; try { Stop-Process -Id $_.Id -Force -ErrorAction Stop } catch {} }
}
$lines += "killed=" + ($victims -join ',')
Start-Sleep -Seconds 6
# close any surviving top-level windows that are not the desktop
$lines += 'visible_windows:'
$cb = [TD+EnumProc]{
    param($h, $l)
    if (-not [TD]::IsWindowVisible($h)) { return $true }
    $sb = New-Object System.Text.StringBuilder 256
    [TD]::GetClassName($h, $sb, 256) | Out-Null
    $t = New-Object System.Text.StringBuilder 256
    [TD]::GetWindowText($h, $t, 256) | Out-Null
    $cls = $sb.ToString()
    if ($cls -in @('Progman', 'WorkerW', 'Shell_TrayWnd', 'Windows.UI.Core.CoreWindow', 'ApplicationFrameWindow')) { return $true }
    $script:lines += ("  " + $cls + " | " + $t.ToString())
    return $true
}
[TD]::EnumWindows($cb, [IntPtr]::Zero) | Out-Null
Start-Sleep -Seconds 1
Shot 'C:\px-signup\tidy0.png'
$env:HTTP_PROXY = 'http://127.0.0.1:8888'
$env:HTTPS_PROXY = 'http://127.0.0.1:8888'
$exe = Join-Path $env:LOCALAPPDATA 'Roblox/Versions/version-2366ba214ec740ca/RobloxPlayerBeta.exe'
$p = Start-Process -FilePath $exe -PassThru
$lines += "pid=" + $p.Id
Start-Sleep -Seconds 42
Shot 'C:\px-signup\tidy1.png'
$lines += "running=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count
$lines | Out-File $out -Encoding ascii
