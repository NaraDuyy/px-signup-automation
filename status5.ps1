"---M---"
Get-Content 'C:\px-signup\go_m2.out' -Tail 3 -ErrorAction SilentlyContinue
"---B1---"
Get-Content 'C:\px-signup\batch_18080.log' -Tail 2
"---B2---"
Get-Content 'C:\px-signup\batch_18081.log' -Tail 2
"---FP---"
foreach ($i in 2, 3) {
    $p = "C:\LDPlayer\LDPlayer9\vms\config\leidian$i.config"
    $j = Get-Content $p -Raw
    $aid = [regex]::Match($j, '"propertySettings\.androidId"\s*:\s*"([^"]*)"').Groups[1].Value
    $imei = [regex]::Match($j, '"propertySettings\.phoneIMEI"\s*:\s*"([^"]*)"').Groups[1].Value
    $mac = [regex]::Match($j, '"propertySettings\.macAddress"\s*:\s*"([^"]*)"').Groups[1].Value
    "idx$i aid=$aid imei=$imei mac=$mac"
}
"---OK---"
(Select-String -Path 'C:\px-signup\batch_18080.log' -Pattern 'rc=0' | Measure-Object).Count
(Select-String -Path 'C:\px-signup\batch_18081.log' -Pattern 'rc=0' | Measure-Object).Count
