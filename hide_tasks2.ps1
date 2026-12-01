# Re-point the three tasks at windowless launchers by editing their exported XML.
# Register-ScheduledTask -Xml keeps triggers, principal and settings as-is
# (including the PT10M limit on px-rental-sync).

$pyw  = 'C:\Users\ADMIN\AppData\Local\Programs\Python\Python313\pythonw.exe'
$wscr = 'C:\Windows\System32\wscript.exe'
$repo = 'C:\Users\ADMIN\Desktop\roblox-account-checker'
$vbs  = Join-Path $repo 'run_hidden.vbs'

function XmlEsc($s) { $s -replace '&','&amp;' -replace '<','&lt;' -replace '>','&gt;' }

function RePoint($name, $exe, $arg) {
    $xml = Export-ScheduledTask -TaskName $name
    $xml = [regex]::Replace($xml, '<Command>.*?</Command>', '<Command>' + (XmlEsc $exe) + '</Command>', 'Singleline')
    if ($xml -match '<Arguments>.*?</Arguments>') {
        $xml = [regex]::Replace($xml, '<Arguments>.*?</Arguments>', '<Arguments>' + (XmlEsc $arg) + '</Arguments>', 'Singleline')
    } elseif ($arg) {
        $xml = $xml -replace '</Command>', ('</Command><Arguments>' + (XmlEsc $arg) + '</Arguments>')
    }
    Register-ScheduledTask -TaskName $name -Xml $xml -Force | Out-Null
    $v = Get-ScheduledTask -TaskName $name
    "$name -> " + $v.Actions[0].Execute + " | " + $v.Actions[0].Arguments +
        " | limit=" + $v.Settings.ExecutionTimeLimit + " | every " + $v.Triggers[0].Repetition.Interval
}

RePoint 'px-rental-sync'   $pyw  ('"' + (Join-Path $repo 'rental_sync.py') + '"')
RePoint 'px-rental-import' $wscr ('//nologo "' + $vbs + '" "cmd /c ' + (Join-Path $repo 'rental_import.bat') + '"')
RePoint 'px-stocker-sync'  $wscr ('//nologo "' + $vbs + '" "cmd /c C:\VMs\Fleet\sync_stocker.bat"')
