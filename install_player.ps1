$u = 'https://setup.rbxcdn.com/RobloxPlayerLauncher.exe'
$o = 'C:\px-signup\RobloxPlayerLauncher.exe'
try {
    (New-Object Net.WebClient).DownloadFile($u, $o)
    "downloaded " + (Get-Item $o).Length
} catch {
    "dl_fail " + $_.Exception.Message
    exit 1
}
Start-Process -FilePath $o -ArgumentList '/silent' -Wait -ErrorAction SilentlyContinue
Start-Sleep -Seconds 25
$v = Get-ChildItem 'C:\Program Files\Roblox\Versions' -ErrorAction SilentlyContinue
"versions=" + @($v).Count
$v | ForEach-Object { "  " + $_.Name }
$exe = Get-ChildItem 'C:\Program Files\Roblox\Versions\*\RobloxPlayerBeta.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
if ($exe) { "player_exe=" + $exe.FullName } else { "player_exe=missing" }
