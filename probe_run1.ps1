$ErrorActionPreference = 'SilentlyContinue'
Set-Content -Path 'C:\px-signup\mode.txt' -Value 'shot' -NoNewline -Encoding ASCII
schtasks /run /tn px_cycle | Out-Null
Start-Sleep -Seconds 14
$v = schtasks /query /tn px_cycle /v /fo list
($v | Select-String -Pattern 'Last Run Time|Last Result|Status|Task To Run') | ForEach-Object { $_.Line.Trim() }
"--- pxrun.out ---"
"mtime=" + (Get-Item 'C:\px-signup\pxrun.out').LastWriteTime.ToString('HH:mm:ss') + " now=" + (Get-Date).ToString('HH:mm:ss')
Get-Content 'C:\px-signup\pxrun.out' -Tail 10
"--- newest png ---"
Get-ChildItem 'C:\px-signup\*.png' | Sort-Object LastWriteTime -Descending | Select-Object -First 2 |
    ForEach-Object { "  " + $_.Name + " " + $_.Length + " " + $_.LastWriteTime.ToString('HH:mm:ss') }
