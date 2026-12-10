$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\multi2.txt'
$lines = @()
$exe = 'C:\Program Files\Roblox\Versions\version-70bb79661b974de9\RobloxPlayerBeta.exe'
$lines += "exe_exists=" + (Test-Path $exe)
$before = (Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Measure-Object).Count
$lines += "before=" + $before
Start-Process -FilePath $exe -ArgumentList '-app' -WorkingDirectory (Split-Path $exe) -ErrorAction SilentlyContinue
Start-Sleep -Seconds 15
$mid = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue
$lines += "after_app=" + ($mid | Measure-Object).Count + " ids=" + (($mid | ForEach-Object { $_.Id }) -join ',')
if (($mid | Measure-Object).Count -le $before) {
    $lines += "app_flag_singleton_blocked"
    Start-Process -FilePath $exe -ArgumentList '-app','-baseUrl','https://www.roblox.com' -WorkingDirectory (Split-Path $exe) -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 15
    $mid2 = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue
    $lines += "after_baseurl=" + ($mid2 | Measure-Object).Count + " ids=" + (($mid2 | ForEach-Object { $_.Id }) -join ',')
}
$lines += "--- mutex check"
$lines += (Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object Id, StartTime, @{n='WS_MB';e={[int]($_.WorkingSet64/1MB)}} | Format-Table -AutoSize | Out-String -Width 120)
$lines | Out-File $out -Encoding ascii
