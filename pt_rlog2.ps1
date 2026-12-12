'py=' + (@(Get-Process python -ErrorAction SilentlyContinue)).Count
'out18112=' + ((Get-Content 'C:\px-signup\relay_18112.out' -Tail 8 -ErrorAction SilentlyContinue) -join ' | ')
'err18112=' + ((Get-Content 'C:\px-signup\relay_18112_err.out' -Tail 8 -ErrorAction SilentlyContinue) -join ' | ')
'--- relay.log tail ---'
(Get-Content 'C:\px-signup\relay.log' -Tail 14 -ErrorAction SilentlyContinue) -join "`r`n"
