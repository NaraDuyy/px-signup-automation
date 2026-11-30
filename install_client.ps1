$ErrorActionPreference = "Stop"
$meta = Invoke-RestMethod -Uri "https://clientsettingscdn.roblox.com/v2/client-version/WindowsPlayer" -UseBasicParsing
$ver = $meta.clientVersionUpload
"version=" + $ver
$dest = Join-Path $env:LOCALAPPDATA ("Roblox\Versions\" + $ver)
New-Item -ItemType Directory -Force -Path $dest | Out-Null
$zip = Join-Path $env:TEMP ("rbx-" + $ver + ".zip")
if (-not (Test-Path $zip)) {
  Invoke-WebRequest -Uri ("https://setup.rbxcdn.com/" + $ver + "-RobloxPlayer.zip") -OutFile $zip -UseBasicParsing
}
"zip_bytes=" + (Get-Item $zip).Length
Expand-Archive -Path $zip -DestinationPath $dest -Force
$exe = Join-Path $dest "RobloxPlayerBeta.exe"
"exe_present=" + (Test-Path $exe)
$key = "HKCU:\Software\Classes\roblox-player\shell\open\command"
New-Item -Path $key -Force | Out-Null
Set-ItemProperty -Path $key -Name "(default)" -Value ('"' + $exe + '" "%1"')
"protocol=" + (Get-ItemProperty $key)."(default)"
