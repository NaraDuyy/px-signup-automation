"--- files under vms\config ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\config' -Recurse -File | Select-Object -First 40 | ForEach-Object { "$($_.FullName.Replace('C:\LDPlayer\LDPlayer9\vms\config\','')) $($_.Length)" }
"--- files containing 720 width ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms' -Recurse -File -Include *.config,*.ini,*.json,*.xml -ErrorAction SilentlyContinue | ForEach-Object {
    $t = Get-Content $_.FullName -Raw -ErrorAction SilentlyContinue
    if ($t -and ($t -match '"width"\s*:\s*720' -or $t -match '720x1280')) {
        "$($_.FullName.Replace('C:\LDPlayer\LDPlayer9\',''))"
    }
}
