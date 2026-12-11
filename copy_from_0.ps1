$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
function Log($m) { Add-Content 'C:\px-signup\cp0.log' ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
Get-CimInstance Win32_Process -Filter "Name='dnplayer.exe'" -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
for ($i = 0; $i -lt 40; $i++) { if (-not (Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)) { break }; Start-Sleep -Seconds 3 }
Log ('stopped boxes=' + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count))
$dir = 'C:\LDPlayer\LDPlayer9\vms\leidian6'
$cfg = 'C:\LDPlayer\LDPlayer9\vms\config\leidian6.config'
Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item $cfg -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
& $ld copy --name rb6 --from 0 | Out-Null
$rc = $LASTEXITCODE
Start-Sleep -Seconds 6
Log "copy_from_0 rc=$rc"
if (-not (Test-Path "$dir\leidian.vbox")) {
    Log 'vbox missing -> synth from leidian0'
    $vb = Get-Content 'C:\LDPlayer\LDPlayer9\vms\leidian0\leidian.vbox' -Raw
    $vb = $vb -replace 'leidian0', 'leidian6'
    $vb = $vb -replace '0eee-000000000000', '0eee-000000000006'
    $mac = '00DB' + ((48..57) + (97..102) | Get-Random -Count 8 | ForEach-Object { [char]$_ }) -join ''
    $vb = $vb -replace 'MACAddress="[0-9A-Fa-f]{12}"', ('MACAddress="' + $mac.ToUpper() + '"')
    Set-Content "$dir\leidian.vbox" -Value $vb -Encoding UTF8
    $c = Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian0.config' -Raw
    $c = $c -replace '"statusSettings.playerName": "[^"]*"', '"statusSettings.playerName": "rb6"'
    $c = $c -replace '"propertySettings.macAddress": "[^"]*"', ('"propertySettings.macAddress": "' + $mac.ToUpper() + '"')
    Set-Content $cfg -Value $c -Encoding UTF8
}
Log ('vbox=' + (Test-Path "$dir\leidian.vbox") + ' cfg=' + (Test-Path $cfg) + ' data=' + (Test-Path "$dir\data.vmdk"))
if (Test-Path "$dir\data.vmdk") { Log ('data_bytes=' + (Get-Item "$dir\data.vmdk").Length) }
& $ld modify --index 6 --cpu 2 --memory 2048 --resolution 720,1280,320 | Out-Null
& $ld rename --index 6 --title "rb6" | Out-Null
Log 'CP0_DONE'
