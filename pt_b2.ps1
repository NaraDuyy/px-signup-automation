$out = 'C:\px-signup\b2.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
# 1. apk present?
$apk = Get-ChildItem 'C:\px-signup\*.apk' -ErrorAction SilentlyContinue | Sort-Object Length -Descending | Select-Object -First 1
if ($apk) { A ('apk=' + $apk.Name + ' ' + $apk.Length + 'B') } else { A 'APK MISSING' }
# 2. bake adbDebug into base
$bcfg = 'C:\LDPlayer\LDPlayer9\vms\config\leidian0.config'
$raw = [System.IO.File]::ReadAllText($bcfg)
if ($raw -match '"basicSettings\.adbDebug":\s*0') { $raw = $raw -replace '"basicSettings\.adbDebug":\s*0', '"basicSettings.adbDebug": 1'; [System.IO.File]::WriteAllText($bcfg, $raw); A 'base_patched=1' }
elseif ($raw -notmatch 'adbDebug') { $i = $raw.IndexOf('{'); $raw = $raw.Substring(0, $i + 1) + "`r`n    `"basicSettings.adbDebug`": 1," + $raw.Substring($i + 1); [System.IO.File]::WriteAllText($bcfg, $raw); A 'base_injected=1' }
else { A 'base_already_on' }
# 3. stop anything on 2, clone base -> index 2
(& $lc quit --index 2) 2>&1 | Out-Null
Start-Sleep -Seconds 3
A ('copy=' + (((& $lc copy --name 'LDPlayer-2' --from 0) 2>&1) -join ' ') + ' rc=' + $LASTEXITCODE)
Start-Sleep -Seconds 5
$idx = 2
$cfgs = Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\config\leidian*.config' | Where-Object { $_.Name -match 'leidian(\d+)\.config' } | ForEach-Object { [int]($_.Name -replace '\D', '') } | Sort-Object
A ('configs=' + ($cfgs -join ','))
$new = ($cfgs | Measure-Object -Maximum).Maximum
A ('new_index=' + $new)
$nc = "C:\LDPlayer\LDPlayer9\vms\config\leidian$new.config"
if (Test-Path $nc) {
    $r2 = [System.IO.File]::ReadAllText($nc)
    if ($r2 -match '"basicSettings\.adbDebug":\s*0') { $r2 = $r2 -replace '"basicSettings\.adbDebug":\s*0', '"basicSettings.adbDebug": 1'; [System.IO.File]::WriteAllText($nc, $r2); A 'clone_patched=from0' }
    elseif ($r2 -notmatch 'adbDebug') { $i = $r2.IndexOf('{'); $r2 = $r2.Substring(0, $i + 1) + "`r`n    `"basicSettings.adbDebug`": 1," + $r2.Substring($i + 1); [System.IO.File]::WriteAllText($nc, $r2); A 'clone_injected=1' }
    else { A 'clone_has_key' }
}
# 4. boot via cloned task
$xml = [xml](Get-Content 'C:\px-signup\ld1boot.xml' -Raw)
$ns = New-Object System.Xml.XmlNamespaceManager($xml.NameTable)
$ns.AddNamespace('t', 'http://schemas.microsoft.com/windows/2004/02/mit/task')
($xml.SelectSingleNode('//t:Actions/t:Exec/t:Arguments', $ns)).InnerText = ('launch --index ' + $new)
$xml.Save('C:\px-signup\ld2boot.xml')
(& schtasks /create /tn ld2boot /xml 'C:\px-signup\ld2boot.xml' /f) 2>&1 | Out-Null
(& schtasks /run /tn ld2boot) 2>&1 | Out-Null
A ('booted idx=' + $new)
Start-Sleep -Seconds 75
(& $a kill-server) 2>&1 | Out-Null; (& $a start-server) 2>&1 | Out-Null
$port = 5555 + (2 * $new)
(& $a connect ('127.0.0.1:' + $port)) 2>&1 | Out-Null
Start-Sleep -Seconds 12
A ('port=' + $port + ' devs=' + (((& $a devices 2>&1) -join ' ').Trim()))
A ('wm=' + (((& $a -s ('127.0.0.1:' + $port) shell wm size 2>&1) -join '')))
A ('id=' + (((& $a -s ('127.0.0.1:' + $port) shell id 2>&1) -join '')))
A ('pkg=' + (((& $a -s ('127.0.0.1:' + $port) shell pm list packages com.roblox.client 2>&1) -join '')))
(Get-Content $out -Raw)
