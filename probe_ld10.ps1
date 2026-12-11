$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
"stopping leftovers:"
& "$ld\ldconsole.exe" quit --name rb1 | Out-Null
Start-Sleep -Seconds 5
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = "`"$ld\ldconsole.exe`" launch --name rb1" }
"wmi_return=" + $r.ReturnValue + " pid=" + $r.ProcessId
foreach ($i in 1..5) {
    Start-Sleep -Seconds 12
    $l = (& "$ld\ldconsole.exe" list2) | Where-Object { $_ -match ',rb1,' }
    "  t+" + ($i*12) + "s  " + $l
}
"--- apk retry ---"
$out = 'C:\px-signup\roblox.xapk'
$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36'
$res = & curl.exe -L -s -A $ua -o $out -w "%{http_code} %{url_effective} %{size_download}" --noproxy '*' --max-time 600 "https://d.apkpure.com/b/XAPK/com.roblox.client?version=latest"
"result=$res"
if (Test-Path $out) { "size_mb=" + [math]::Round((Get-Item $out).Length/1MB,2) }
