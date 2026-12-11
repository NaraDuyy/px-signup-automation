$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
& "$ld\ldconsole.exe" quit --index 0 | Out-Null
Start-Sleep -Seconds 8
& "$ld\ldconsole.exe" remove --name rb1 | Out-Null
Start-Sleep -Seconds 3
"--- copy 0 -> rb2 ---"
& "$ld\ldconsole.exe" copy --name rb2 --from 0
Start-Sleep -Seconds 3
(& "$ld\ldconsole.exe" list2) | ForEach-Object { "  " + $_ }
"--- rb2 dir ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\leidian2' -ErrorAction SilentlyContinue | ForEach-Object { "  " + $_.Name + " " + $_.Length }
"--- fresh identity + adb ---"
& "$ld\ldconsole.exe" modify --name rb2 --manufacturer samsung --model SM-G973F --imei auto --imsi auto --simserial auto --androidid auto --mac auto
$cfg = "$ld\vms\config\leidian2.config"
if (Test-Path $cfg) {
    $j = Get-Content $cfg -Raw | ConvertFrom-Json
    $j | Add-Member -NotePropertyName 'basicSettings.adbDebug' -NotePropertyValue 1 -Force
    $j | Add-Member -NotePropertyName 'basicSettings.rootPermission' -NotePropertyValue $true -Force
    [IO.File]::WriteAllText($cfg, ($j | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding($false)))
    "cfg adb=" + ((Get-Content $cfg -Raw | ConvertFrom-Json).'basicSettings.adbDebug')
}
"--- launch via task ---"
$vbs = @(
  'Set sh = CreateObject("WScript.Shell")',
  'sh.Run "cmd /c C:\LDPlayer\LDPlayer9\ldconsole.exe launch --name rb2 >> C:\px-signup\ldlaunch.out 2>&1", 0, False',
  'WScript.Sleep 3600000'
)
Set-Content -Path 'C:\px-signup\px_cycle.vbs' -Value $vbs -Encoding ASCII
schtasks /end /tn px_cycle | Out-Null
Get-Process wscript -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
schtasks /run /tn px_cycle | Out-Null
Start-Sleep -Seconds 60
"--- list2 ---"
(& "$ld\ldconsole.exe" list2) | ForEach-Object { "  " + $_ }
"--- ldlaunch ---"
Get-Content 'C:\px-signup\ldlaunch.out'
