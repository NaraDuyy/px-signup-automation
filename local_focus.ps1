param([string]$proc = 'mstsc')
Add-Type -Path 'C:\Users\ADMIN\Desktop\roblox-account-checker\ui3.dll'
Add-Type @'
using System;
using System.Runtime.InteropServices;
using System.Text;
public class Win {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  public static string Cls(IntPtr h) { StringBuilder s = new StringBuilder(256); GetClassName(h, s, 256); return s.ToString(); }
}
'@
[UI3]::DpiAware() | Out-Null
Get-Process $proc -ErrorAction SilentlyContinue | ForEach-Object {
  $h = $_.MainWindowHandle
  if ($h -ne [IntPtr]::Zero) {
    if ([Win]::IsIconic($h)) { [Win]::ShowWindow($h, 9) | Out-Null; Start-Sleep -Milliseconds 600 }
    [Win]::SetForegroundWindow($h) | Out-Null
    $cls = [Win]::Cls($h)
    "pid=$($_.Id) hwnd=$h cls=$cls title=$($_.MainWindowTitle)"
  } else { "pid=$($_.Id) no-main-window" }
}
Start-Sleep -Milliseconds 800
