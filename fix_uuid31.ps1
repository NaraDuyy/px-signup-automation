$v = 'C:\LDPlayer\LDPlayer9\vms\leidian31\leidian.vbox'
$raw = Get-Content $v -Raw
$raw = $raw.Replace('name="leidian2"', 'name="leidian31"')
$raw = $raw.Replace('-000000000002}', '-00000000001F}')
$raw = $raw.Replace('-000000000002"', '-00000000001F"')
Set-Content $v -Value $raw -Encoding UTF8
(($raw -split "`n" | Where-Object { $_ -match 'Machine uuid|data.vmdk' }) -join ' ; ').Trim()
