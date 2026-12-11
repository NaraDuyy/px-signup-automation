"--- ld services ---"
Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object { $_.PathName -match 'ldplayer9box|Ld9Box|ldvbox' } | ForEach-Object { "$($_.Name) state=$($_.State) start=$($_.StartMode) path=$($_.PathName)" }
"--- killing ui + svc ---"
Get-CimInstance Win32_Process -Filter "Name='dnplayer.exe'" -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Get-Process Ld9BoxSVC -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.Id -Force }
Start-Sleep -Seconds 4
"--- restart ---"
Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object { $_.PathName -match 'ldplayer9box|Ld9Box|ldvbox' } | ForEach-Object {
    Restart-Service -Name $_.Name -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
}
Start-Sleep -Seconds 5
Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object { $_.PathName -match 'ldplayer9box|Ld9Box|ldvbox' } | ForEach-Object { "$($_.Name) now=$($_.State)" }
"--- cpu ---"
Get-CimInstance Win32_Processor | ForEach-Object { "load=$($_.LoadPercentage)" }
