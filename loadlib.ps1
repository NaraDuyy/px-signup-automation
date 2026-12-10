Add-Type @'
using System;
using System.Runtime.InteropServices;
public class LibT {
  [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
  public static extern IntPtr LoadLibrary(string p);
  [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
  public static extern IntPtr LoadLibraryEx(string p, IntPtr h, uint flags);
  [DllImport("kernel32.dll")] public static extern uint GetLastError();
}
'@
$p = 'C:\Users\ADMIN\AppData\Local\Roblox\Versions\version-70bb79661b974de9\WebView2Loader.dll'
"{0} exists={1}" -f $p, (Test-Path $p)
$h = [LibT]::LoadLibrary($p)
"LoadLibrary h=$h err=$([LibT]::GetLastError())"
$h2 = [LibT]::LoadLibraryEx($p, [IntPtr]::Zero, 0x1000)
"LoadLibraryEx(DEFAULT_DIRS) h=$h2 err=$([LibT]::GetLastError())"
