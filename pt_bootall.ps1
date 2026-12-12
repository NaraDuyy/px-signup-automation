$slots = @(2,3,12,13,20,30,32,14,15,16,17,18,19,21,22,23,24,25,26,27)
$errs = $null
[System.Management.Automation.PSParser]::Tokenize((Get-Content 'C:\px-signup\ld_signup_pt.ps1' -Raw), [ref]$errs) | Out-Null
'parse_errors=' + $errs.Count
Set-Content 'C:\px-signup\instances.txt' (($slots) -join "`r`n") -Encoding ASCII
(& schtasks /end /tn px_cycle 2>&1) | Out-Null
Start-Sleep -Seconds 2
(& schtasks /run /tn px_cycle 2>&1) | Out-Null
Start-Sleep -Seconds 240
'boxes=' + (@(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)).Count
