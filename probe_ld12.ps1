$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
$vbs = @(
  'CreateObject("WScript.Shell").Run "cmd /c C:\LDPlayer\LDPlayer9\ldconsole.exe launch --name rb1", 0, False'
)
Set-Content -Path 'C:\px-signup\px_cycle.vbs' -Value $vbs -Encoding ASCII
schtasks /end /tn px_cycle | Out-Null
Get-Process wscript -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
schtasks /run /tn px_cycle | Out-Null
"launch requested via task"
Start-Sleep -Seconds 45
"--- list2 ---"
(& "$ld\ldconsole.exe" list2) | ForEach-Object { "  " + $_ }
"--- hosts ---"
foreach ($h in 'https://data.winudf.com/','https://d.apkpure.net/b/APK/com.roblox.client?version=latest','https://download.apkpure.com/','https://apkcombo.com/','https://download.apkcombo.com/','https://uptodown.com/','https://d.apkpure.com/') {
    $c = & curl.exe -s -o NUL -w "%{http_code}" -A 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/120.0' --noproxy '*' --max-time 12 -L $h
    "  $h -> $c"
}
