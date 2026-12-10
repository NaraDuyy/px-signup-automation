$out = 'C:\px-signup\win.txt'
$lines = @()
try {
    Add-Type -AssemblyName System.Drawing
    $lines += "--- processes ---"
    $procs = @(Get-Process RobloxPlayerBeta -ErrorAction Stop)
    foreach ($p in $procs) {
        $st = '?'
        try { $st = $p.StartTime.ToString('HH:mm:ss') } catch {}
        $lines += ("pid=" + $p.Id + " start=" + $st + " mwh=" + $p.MainWindowHandle + " title='" + $p.MainWindowTitle + "'")
    }
    $lines += "--- system info ---"
    $lines += "session=" + (Get-Process -Id $PID).SessionId + " user=" + [Environment]::UserName
    Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WG2 {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
}
"@
$lines += "fg=" + [WG2]::GetForegroundWindow()
[WG2]::SetCursorPos(950, 466) | Out-Null
Start-Sleep -Milliseconds 250
[WG2]::SetCursorPos(960, 466) | Out-Null
Start-Sleep -Milliseconds 1200
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\hov.png')
$g.Dispose(); $b.Dispose()
$lines += "shot=ok"
} catch {
    $lines += ("ERR: " + $_.Exception.Message)
}
$lines | Out-File $out -Encoding ascii
