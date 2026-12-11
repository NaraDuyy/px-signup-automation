$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
for ($i = 1; $i -le 5; $i++) {
    "--- attempt $i ---"
    & "$ld\ldconsole.exe" launch --name rb2 | Out-Null
    Start-Sleep -Seconds 18
    $l = (& "$ld\ldconsole.exe" list2) | Where-Object { $_ -match ',rb2,' } | Select-Object -First 1
    "  " + $l
    $st = ($l -split ',')[4]
    if ($st -ne '0') { "  started"; break }
    "  not started; vm log tail:"
    Get-Content 'C:\LDPlayer\LDPlayer9\vms\leidian2\Logs\VBox.log' -Tail 6 -ErrorAction SilentlyContinue | ForEach-Object { "    " + $_ }
    Get-Process dnplayer -ErrorAction SilentlyContinue | ForEach-Object { "    dnplayer " + $_.Id + " sess=" + $_.SessionId }
}
"--- final ---"
(& "$ld\ldconsole.exe" list2) | ForEach-Object { "  " + $_ }
