$out = 'C:\px-signup\ld1.txt'
'' | Set-Content $out
function A($m) { Add-Content $out ((Get-Date -Format 'HH:mm:ss') + ' ' + $m) }
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
# boot via interactive task (SSH-launched ldconsole starts nothing)
$src = 'C:\px-signup\px_cycle.xml'
if (Test-Path $src) {
    $xml = [xml](Get-Content $src -Raw)
    $ns = New-Object System.Xml.XmlNamespaceManager($xml.NameTable)
    $ns.AddNamespace('t', 'http://schemas.microsoft.com/windows/2004/02/mit/task')
    ($xml.SelectSingleNode('//t:Actions/t:Exec/t:Command', $ns)).InnerText = $lc
    ($xml.SelectSingleNode('//t:Actions/t:Exec/t:Arguments', $ns)).InnerText = 'launch --index 1'
    $xml.Save('C:\px-signup\ld1boot.xml')
    (& schtasks /create /tn ld1boot /xml 'C:\px-signup\ld1boot.xml' /f) 2>&1 | Out-Null
    (& schtasks /run /tn ld1boot) 2>&1 | Out-Null
    A 'boot task run=ld1boot'
} else { A 'px_cycle.xml MISSING' }
Start-Sleep -Seconds 50
A ('boxes=' + (@(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)).Count)
(& $a connect 127.0.0.1:5557) 2>&1 | Out-Null
Start-Sleep -Seconds 5
A ('devs=' + (((& $a devices 2>&1) -join ' ').Trim()))
$d = '127.0.0.1:5557'
A ('wm=' + (((& $a -s $d shell wm size 2>&1) -join '')))
A ('ver=' + (((& $a -s $d shell dumpsys package com.roblox.client 2>&1 | Select-String 'versionName' | Select-Object -First 1) -join '')))
Remove-Item 'C:\px-signup\shots\os1_*.png' -Force -ErrorAction SilentlyContinue
Remove-Item 'C:\px-signup\shots\os17_*.png' -Force -ErrorAction SilentlyContinue
A 'rm_shots=deleted'
(Get-Content $out -Raw)
