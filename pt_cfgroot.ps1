foreach ($i in @(2,17)) {
    $p = "C:\LDPlayer\LDPlayer9\vms\config\leidian$i.config"
    "--- leidian$i ---"
    (Get-Content $p -Raw) -split "`n" | Where-Object { $_ -match 'root|Root|adb|Adb|resolution' } | ForEach-Object { $_.Trim().Substring(0, [Math]::Min(120, $_.Trim().Length)) }
}
