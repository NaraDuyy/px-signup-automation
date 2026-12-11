$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$dir = 'C:\LDPlayer\LDPlayer9\vms\leidian4'
$cfg = 'C:\LDPlayer\LDPlayer9\vms\config\leidian4.config'
Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item $cfg -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
$t0 = Get-Date
& $ld copy --name rb4 --from rb2
"copy_by_name_rc=$LASTEXITCODE secs=" + [int]((Get-Date) - $t0).TotalSeconds
Start-Sleep -Seconds 5
"vbox=" + (Test-Path "$dir\leidian.vbox")
if (Test-Path $dir) { Get-ChildItem $dir | ForEach-Object { $_.Name + ' ' + $_.Length } }
