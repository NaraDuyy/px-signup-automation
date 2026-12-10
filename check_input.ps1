$ErrorActionPreference = 'SilentlyContinue'
"---pads---"
Get-PnpDevice -Class HIDClass -Status OK |
  Where-Object { $_.FriendlyName -match 'XBOX|Game|Controller|045E' } |
  Select-Object FriendlyName, InstanceId | Format-Table -AutoSize | Out-String
"---all-045E---"
Get-PnpDevice | Where-Object { "$($_.InstanceId)" -match '045E' } |
  Select-Object Status, Class, FriendlyName, InstanceId | Format-Table -AutoSize | Out-String
"---procs---"
Get-Process python, pythonw, vg_srv | Select-Object Name, Id | Format-Table -AutoSize | Out-String
"---port9999---"
[bool](Get-NetTCPConnection -LocalPort 9999 -State Listen)
"---client---"
[bool](Get-Process RobloxPlayerBeta)
