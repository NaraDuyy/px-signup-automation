# Make the three scheduled tasks run without a console window.
#   px-rental-sync   -> pythonw.exe (no console at all)
#   px-rental-import -> wscript.exe run_hidden.vbs "cmd /c ...bat"
#   px-stocker-sync  -> wscript.exe run_hidden.vbs "cmd /c ...bat"
# Schedules, principal and settings (incl. the PT10M limit) are preserved because
# only the action is replaced.

$repo   = 'C:\Users\ADMIN\Desktop\roblox-account-checker'
$pyw    = 'C:\Users\ADMIN\AppData\Local\Programs\Python\Python313\pythonw.exe'
$wscr   = 'C:\Windows\System32\wscript.exe'
$vbs    = Join-Path $repo 'run_hidden.vbs'

if (-not (Test-Path $pyw)) { throw "pythonw.exe not found at $pyw" }
if (-not (Test-Path $vbs)) { throw "run_hidden.vbs not found at $vbs" }

function Set-Action($name, $exe, $args) {
    $t = Get-ScheduledTask -TaskName $name -ErrorAction Stop
    $a = New-ScheduledTaskAction -Execute $exe -Argument $args -WorkingDirectory $repo
    Set-ScheduledTask -TaskName $name -Action $a | Out-Null
    $v = Get-ScheduledTask -TaskName $name
    "$name -> " + $v.Actions[0].Execute + " | " + $v.Actions[0].Arguments +
        " | limit=" + $v.Settings.ExecutionTimeLimit + " | every " +
        $v.Triggers[0].Repetition.Interval
}

Set-Action 'px-rental-sync' $pyw ('"' + (Join-Path $repo 'rental_sync.py') + '"')
Set-Action 'px-rental-import' $wscr ('//nologo "' + $vbs + '" "cmd /c ' + (Join-Path $repo 'rental_import.bat') + '"')
Set-Action 'px-stocker-sync' $wscr ('//nologo "' + $vbs + '" "cmd /c C:\VMs\Fleet\sync_stocker.bat"')
