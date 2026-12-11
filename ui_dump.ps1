$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a -s $d shell uiautomator dump /sdcard/ui.xml) | Out-Null
(& $a -s $d pull /sdcard/ui.xml C:\px-signup\ui.xml) 2>&1 | Out-Null
$xml = Get-Content 'C:\px-signup\ui.xml' -Raw
$nodes = [regex]::Matches($xml, '<node[^>]*>')
foreach ($n in $nodes) {
    $t = $n.Value
    if ($t -match 'text="([^"]*)"') { $txt = $Matches[1] } else { $txt = '' }
    if ($t -match 'class="([^"]*)"') { $cls = $Matches[1] } else { $cls = '' }
    if ($t -match 'bounds="([^"]*)"') { $b = $Matches[1] } else { $b = '' }
    if ($t -match 'enabled="([^"]*)"') { $en = $Matches[1] } else { $en = '' }
    if ($t -match 'clickable="([^"]*)"') { $ck = $Matches[1] } else { $ck = '' }
    if ($txt -or $ck -eq 'true') {
        "$cls | text=$txt | bounds=$b | enabled=$en clickable=$ck"
    }
}
