$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Drawing
$LOG = 'C:\px-signup\fg1.txt'
function W([string]$m) { Add-Content -Path $LOG -Value $m -Encoding ascii }
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class FG {
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  public static string Info() {
    IntPtr h = GetForegroundWindow();
    StringBuilder c = new StringBuilder(256); GetClassName(h, c, 256);
    StringBuilder t = new StringBuilder(256); GetWindowText(h, t, 256);
    return h.ToString() + " cls=" + c.ToString() + " title=" + t.ToString();
  }
}
"@
Remove-Item $LOG -Force
W ("fg_now " + [FG]::Info())
W ("client_hwnd " + [UI3]::FindWindowByClass('WINDOWSCLIENT'))
W ("py=" + @(Get-Process python -ErrorAction SilentlyContinue).Count + " wv2=" + @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count + " rob=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count + " edge=" + @(Get-Process msedge -ErrorAction SilentlyContinue).Count + " volt=" + @(Get-Process Volt -ErrorAction SilentlyContinue).Count)
W ("act=" + [UI3]::Activate('WINDOWSCLIENT'))
W ("fg_after " + [FG]::Info())
