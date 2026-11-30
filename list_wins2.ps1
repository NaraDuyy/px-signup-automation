Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class W3 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetWindowTextW(IntPtr h, StringBuilder s, int c);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint procId);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
}
"@
$rows = New-Object System.Collections.ArrayList
$cb = [W3+EnumProc]{ param($h,$l)
  if ([W3]::IsWindowVisible($h)) {
    $sb = New-Object System.Text.StringBuilder 512
    [void][W3]::GetWindowTextW($h,$sb,512)
    $t = $sb.ToString()
    if ($t.Length -gt 0) {
      $procId = 0; [void][W3]::GetWindowThreadProcessId($h,[ref]$procId)
      $n = (Get-Process -Id $procId -ErrorAction SilentlyContinue).Name
      [void]$rows.Add(("{0,-22} | {1}" -f $n, $t))
    }
  }
  return $true
}
[void][W3]::EnumWindows($cb, [IntPtr]::Zero)
$rows
