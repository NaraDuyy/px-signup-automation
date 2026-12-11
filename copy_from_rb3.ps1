$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
function Log($m) { Add-Content 'C:\px-signup\cp3.log' ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
Get-CimInstance Win32_Process -Filter "Name='dnplayer.exe'" -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
for ($i = 0; $i -lt 40; $i++) { if (-not (Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)) { break }; Start-Sleep -Seconds 3 }
Log ('stopped boxes=' + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count))
$dir = 'C:\LDPlayer\LDPlayer9\vms\leidian5'
$cfg = 'C:\LDPlayer\LDPlayer9\vms\config\leidian5.config'
Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item $cfg -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
& $ld copy --name rb5 --from 3 | Out-Null
$rc = $LASTEXITCODE
Start-Sleep -Seconds 5
Log "copy rc=$rc"
if (-not (Test-Path "$dir\leidian.vbox")) {
    Log 'vbox missing - synthesizing from rb3'
    $vb = Get-Content 'C:\LDPlayer\LDPlayer9\vms\leidian3\leidian.vbox' -Raw
    $vb = $vb -replace 'leidian3', 'leidian5'
    $vb = $vb -replace '0eee-000000000003', '0eee-000000000005'
    $mac = '00DB' + ((48..57) + (97..102) | Get-Random -Count 8 | ForEach-Object { [char]$_ }) -join ''
    $vb = $vb -replace 'MACAddress="[0-9A-Fa-f]{12}"', ('MACAddress="' + $mac.ToUpper() + '"')
    Set-Content "$dir\leidian.vbox" -Value $vb -Encoding UTF8
    $c = Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian3.config' -Raw
    $c = $c -replace '"statusSettings.playerName": "[^"]*"', '"statusSettings.playerName": "rb5"'
    $c = $c -replace '"propertySettings.macAddress": "[^"]*"', ('"propertySettings.macAddress": "' + $mac.ToUpper() + '"')
    Set-Content $cfg -Value $c -Encoding UTF8
}
Log ('vbox=' + (Test-Path "$dir\leidian.vbox") + ' cfg=' + (Test-Path $cfg) + ' data=' + (Test-Path "$dir\data.vmdk"))
& $ld modify --index 5 --cpu 2 --memory 2048 --resolution 720,1280,320 | Out-Null
& $ld rename --index 5 --title "rb5" | Out-Null
Log 'CP3_DONE'
