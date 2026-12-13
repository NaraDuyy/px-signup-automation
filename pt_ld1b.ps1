$out = 'C:\px-signup\ld1b.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$names = @('px_cycle', 'pt20os', 'pt20', 'ldinputd', 'pt20t')
$src = $null
foreach ($n in $names) {
    $x = (& schtasks /query /tn $n /xml 2>$null) -join "`n"
    if ($x -match '<Task ' -and $x -notmatch 'ERROR') { $src = $n; $x | Set-Content 'C:\px-signup\ld1boot.xml' -Encoding Unicode; break }
}
A ('cloned_from=' + $src)
if ($src) {
    $xml = [xml](Get-Content 'C:\px-signup\ld1boot.xml' -Raw)
    $ns = New-Object System.Xml.XmlNamespaceManager($xml.NameTable)
    $ns.AddNamespace('t', 'http://schemas.microsoft.com/windows/2004/02/mit/task')
    $e = $xml.SelectSingleNode('//t:Actions/t:Exec', $ns)
    if ($e) {
        ($e.SelectSingleNode('t:Command', $ns)).InnerText = $lc
        $an = $e.SelectSingleNode('t:Arguments', $ns)
        if ($an) { $an.InnerText = 'launch --index 1' } else { $el = $xml.CreateElement('Arguments', 'http://schemas.microsoft.com/windows/2004/02/mit/task'); $el.InnerText = 'launch --index 1'; $e.AppendChild($el) | Out-Null }
        $xml.Save('C:\px-signup\ld1boot.xml')
        A ('create=' + (((& schtasks /create /tn ld1boot /xml 'C:\px-signup\ld1boot.xml' /f) 2>&1) -join ' '))
        A ('run=' + (((& schtasks /run /tn ld1boot) 2>&1) -join ' '))
    } else { A 'no Exec node' }
}
Start-Sleep -Seconds 55
A ('boxes=' + (@(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)).Count)
(& $a connect 127.0.0.1:5557) 2>&1 | Out-Null
Start-Sleep -Seconds 6
A ('devs=' + (((& $a devices 2>&1) -join ' ').Trim()))
A ('wm=' + (((& $a -s 127.0.0.1:5557 shell wm size 2>&1) -join '')))
A ('ver=' + (((& $a -s 127.0.0.1:5557 shell dumpsys package com.roblox.client 2>&1 | Select-String 'versionName' | Select-Object -First 1) -join '')))
(Get-Content $out -Raw)
