$k = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings"
$cur = Get-ItemProperty -Path $k
"prev_enable=" + $cur.ProxyEnable + " prev_server=" + $cur.ProxyServer + " prev_override=" + $cur.ProxyOverride |
  Out-File "C:\Users\ADMIN\Desktop\roblox-account-checker\sysproxy_prev.txt" -Encoding ascii
Set-ItemProperty -Path $k -Name ProxyEnable -Value 1 -Type DWord
Set-ItemProperty -Path $k -Name ProxyServer -Value "127.0.0.1:8899"
Set-ItemProperty -Path $k -Name ProxyOverride -Value "<local>"
$sig = @'
using System;
using System.Runtime.InteropServices;
public class WinInet {
  [DllImport("wininet.dll", SetLastError = true)]
  public static extern bool InternetSetOption(IntPtr hInternet, int dwOption, IntPtr lpBuffer, int dwBufferLength);
}
'@
Add-Type $sig
[WinInet]::InternetSetOption([IntPtr]::Zero, 39, [IntPtr]::Zero, 0) | Out-Null
[WinInet]::InternetSetOption([IntPtr]::Zero, 37, [IntPtr]::Zero, 0) | Out-Null
"now_enable=" + (Get-ItemProperty -Path $k).ProxyEnable + " now_server=" + (Get-ItemProperty -Path $k).ProxyServer
