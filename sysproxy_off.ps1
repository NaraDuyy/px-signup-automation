$k = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings"
Set-ItemProperty -Path $k -Name ProxyEnable -Value 0 -Type DWord
Set-ItemProperty -Path $k -Name ProxyServer -Value ""
Set-ItemProperty -Path $k -Name ProxyOverride -Value ""
$sig = @'
using System;
using System.Runtime.InteropServices;
public class WinInet2 {
  [DllImport("wininet.dll", SetLastError = true)]
  public static extern bool InternetSetOption(IntPtr hInternet, int dwOption, IntPtr lpBuffer, int dwBufferLength);
}
'@
Add-Type $sig
[WinInet2]::InternetSetOption([IntPtr]::Zero, 39, [IntPtr]::Zero, 0) | Out-Null
[WinInet2]::InternetSetOption([IntPtr]::Zero, 37, [IntPtr]::Zero, 0) | Out-Null
"proxy_enable=" + (Get-ItemProperty -Path $k).ProxyEnable + " proxy_server='" + (Get-ItemProperty -Path $k).ProxyServer + "'"
