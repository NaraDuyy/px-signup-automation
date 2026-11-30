Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class W {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetWindowTextW(IntPtr h, StringBuilder s, int c);
  [DllImport("user32.dll")] public static extern int GetClassNameW(IntPtr h, StringBuilder s, int c);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
}
"@
$out = New-Object System.Collections.ArrayList
[W]::EnumWindows({ param($h,$l)
  if ([W]::IsWindowVisible($h)) {
    $sb = New-Object System.Text.StringBuilder 512
    [void][W]::GetWindowTextW($h,$sb,512)
    $t = $sb.ToString()
    if ($t -match "Proxifier|Trial|Evaluation" ) {
      $cb = New-Object System.Text.StringBuilder 256
      [void][W]::GetClassNameW($h,$cb,256)
      $pid = 0; [void][W]::GetWindowThreadProcessId($h,[ref]$pid)
      [void]$out.Add("hwnd=$h pid=$pid class=$($cb.ToString()) title=[$t]")
    }
  }
  return $true
}, [IntPtr]::Zero) | Out-Null
if ($out.Count -eq 0) { "no proxifier/trial windows" } else { $out }
# also list all top-level visible windows with a title, to spot a nag
"--- all titled windows ---"
[W]::EnumWindows({ param($h,$l)
  if ([W]::IsWindowVisible($h)) {
    $sb = New-Object System.Text.StringBuilder 512
    [void][W]::GetWindowTextW($h,$sb,512)
    $t = $sb.ToString()
    if ($t.Length -gt 0) {
      $pid = 0; [void][W]::GetWindowThreadProcessId($h,[ref]$pid)
      $p = (Get-Process -Id $pid -ErrorAction SilentlyContinue).Name
      [void]$out.Add("$p | $t")
    }
  }
  return $true
}, [IntPtr]::Zero) | Out-Null
$out | Select-Object -Last 14
