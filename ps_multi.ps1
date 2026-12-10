$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\multi.txt'
$lines = @()
function Snap($tag) {
    $p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue
    $lines += "[" + $tag + "] procs=" + ($p | Measure-Object).Count + " ids=" + (($p | ForEach-Object { $_.Id }) -join ',')
    $lines += "[" + $tag + "] windows=" + (($script:wins) -join ',')
}
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class EW2 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  public static string List() {
    StringBuilder sb = new StringBuilder();
    EnumWindows(delegate(IntPtr w, IntPtr l) {
      StringBuilder c = new StringBuilder(128);
      GetClassName(w, c, 128);
      if (c.ToString() == "WINDOWSCLIENT") {
        uint pid; GetWindowThreadProcessId(w, out pid);
        sb.Append(w.ToInt64() + ":p" + pid + ":" + (IsWindowVisible(w) ? "vis" : "hid") + " ");
      }
      return true;
    }, IntPtr.Zero);
    return sb.ToString();
  }
}
"@
$script:wins = @()
Snap 'before'
$lines += "start_second=" + (Start-Process 'roblox-player:1+launchmode:signup' -ErrorAction SilentlyContinue)
Start-Sleep -Seconds 25
$script:wins = @([EW2]::List())
Snap 'after25'
Start-Sleep -Seconds 20
$script:wins = @([EW2]::List())
Snap 'after45'
$lines += "--- all roblox-ish"
$lines += (Get-Process | Where-Object { $_.ProcessName -match 'Roblox' } | Select-Object Id, ProcessName | Format-Table -AutoSize | Out-String -Width 120)
$lines | Out-File $out -Encoding ascii
