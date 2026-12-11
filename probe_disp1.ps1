$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"wm_size=[" + ((& $a -s $d shell wm size) -join '') + "]"
"wm_density=[" + ((& $a -s $d shell wm density) -join '') + "]"
"focus=" + ((& $a -s $d shell dumpsys window | Select-String 'mCurrentFocus' | Select-Object -First 1) -join '')
(& $a -s $d shell screencap -p /sdcard/f1.png) | Out-Null
(& $a -s $d pull /sdcard/f1.png 'C:\px-signup\f1.png') | Out-Null
"shot_bytes=" + (Get-Item 'C:\px-signup\f1.png').Length
Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\px-signup\f1.png')
"shot_px=" + $img.Width + "x" + $img.Height
$img.Dispose()
"--- emulator window rects ---"
Get-Process dnplayer -ErrorAction SilentlyContinue | ForEach-Object { "  dnplayer pid=" + $_.Id + " title=[" + $_.MainWindowTitle + "] rect=" + $_.MainWindowHandle }
Add-Type @"
using System;using System.Runtime.InteropServices;
public class W2 { [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 public struct RECT { public int L,T,R,B; } }
"@
Get-Process dnplayer -ErrorAction SilentlyContinue | ForEach-Object {
    $r = New-Object W2+RECT
    [void][W2]::GetWindowRect($_.MainWindowHandle, [ref]$r)
    "  win " + $_.Id + " rect=" + $r.L + "," + $r.T + " " + ($r.R-$r.L) + "x" + ($r.B-$r.T)
}
"--- startup log ---"
(& $a -s $d logcat -d -t 200) | Select-String -Pattern 'LuaApp|Splash|Loading|startup|GameJoin' | Select-Object -Last 5 | ForEach-Object { "  " + $_.Line.Substring(0,[Math]::Min(150,$_.Line.Length)) }
