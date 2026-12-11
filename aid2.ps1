param([int]$Index = 2, [string]$Aid = '')
$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$cfg = "C:\LDPlayer\LDPlayer9\vms\config\leidian$Index.config"
if ($Aid -eq '') { $Aid = -join (1..16 | ForEach-Object { '0123456789abcdef'[(Get-Random -Maximum 16)] }) }
& $ld quit --index $Index 2>&1 | Out-Null
Start-Sleep -Seconds 8
& $ld modify --index $Index --androidid $Aid 2>&1 | Out-Null
Start-Sleep -Seconds 2
$j = Get-Content $cfg -Raw
$cur = [regex]::Match($j, '"propertySettings\.phoneAndroidId"\s*:\s*"([^"]*)"').Groups[1].Value
if ($cur -ne $Aid) {
    $j = [regex]::Replace($j, '("propertySettings\.phoneAndroidId"\s*:\s*")[^"]*(")', ('${1}' + $Aid + '${2}'))
    Set-Content $cfg -Value $j -Encoding ASCII -NoNewline
}
$cur2 = [regex]::Match((Get-Content $cfg -Raw), '"propertySettings\.phoneAndroidId"\s*:\s*"([^"]*)"').Groups[1].Value
& $ld rename --index $Index --rename ("rb" + $Index) 2>&1 | Out-Null
Set-Content 'C:\px-signup\instances.txt' -Value $Index -Encoding ASCII
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 3
& schtasks /run /tn px_cycle 2>&1 | Out-Null
$port = 5555 + (2 * $Index)
$ok = $false
for ($t = 0; $t -lt 42; $t++) {
    Start-Sleep -Seconds 10
    & $adm connect ("127.0.0.1:" + $port) 2>&1 | Out-Null
    $b = ((& $adm -s ("127.0.0.1:" + $port) shell getprop sys.boot_completed 2>&1) -join '').Trim()
    if ($b -eq '1') { $ok = $true; break }
}
"aid idx=$Index old=$cur new=$cur2 boot=$ok"
