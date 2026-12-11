param([int]$Index = 20)
$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$p = "C:\LDPlayer\LDPlayer9\vms\config\leidian$Index.config"
& $ld quit --index $Index 2>&1 | Out-Null
Start-Sleep -Seconds 8
$j = Get-Content $p -Raw | ConvertFrom-Json
$keep = [ordered]@{}
foreach ($pr in $j.PSObject.Properties) {
    if ($pr.Name -like 'basicSettings.*' -or $pr.Name -like 'advancedSettings.*' -or $pr.Name -like 'networkSettings.*') { continue }
    $keep[$pr.Name] = $pr.Value
}
$keep | ConvertTo-Json -Depth 4 | Set-Content $p -Encoding ASCII
"keys_after=" + ((Get-Content $p -Raw | ConvertFrom-Json).PSObject.Properties.Name -join ',')
Set-Content 'C:\px-signup\instances.txt' -Value $Index -Encoding ASCII
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 2
& schtasks /run /tn px_cycle 2>&1 | Out-Null
$d = "127.0.0.1:" + (5555 + 2 * $Index)
$ok = $false
for ($t = 0; $t -lt 28; $t++) {
    Start-Sleep -Seconds 10
    & $adm connect $d 2>&1 | Out-Null
    if ((((& $adm -s $d shell getprop sys.boot_completed 2>&1) -join '').Trim()) -eq '1') { $ok = $true; break }
}
"boot=$ok"
if ($ok) {
    "size=" + (((& $adm -s $d shell wm size 2>&1) -join ' ').Trim())
    "density=" + (((& $adm -s $d shell wm density 2>&1) -join ' ').Trim())
    & $adm -s $d shell screencap -p /sdcard/g.png 2>&1 | Out-Null
    & $adm -s $d pull /sdcard/g.png "C:\px-signup\shots\geo20e.png" 2>&1 | Out-Null
    Add-Type -AssemblyName System.Drawing
    $img = [System.Drawing.Image]::FromFile("C:\px-signup\shots\geo20e.png")
    "png=$($img.Width)x$($img.Height)"
    $img.Dispose()
}
