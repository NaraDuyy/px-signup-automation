$ErrorActionPreference = 'Stop'
Add-Type -Path 'C:\Users\ADMIN\Desktop\roblox-account-checker\ui3.dll'
Add-Type -AssemblyName System.Drawing
$SCR = 'C:\Users\ADMIN\AppData\Local\hermes\cache\scratch'
function Shot([string]$name) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save("$SCR\$name.png"); $g.Dispose(); $b.Dispose()
}
[UI3]::DpiAware() | Out-Null
"act=" + [UI3]::Activate('TscShellContainerClass')
Start-Sleep -Milliseconds 700
$suffix = -join ((97..122) | Get-Random -Count 7 | ForEach-Object { [char]$_ })
$user = 'duy' + $suffix
"user=$user len=$($user.Length)"
[UI3]::ClickVD(1150, 282, 90) | Out-Null
Start-Sleep -Milliseconds 800
[UI3]::KeyCtrl(0x41)
Start-Sleep -Milliseconds 350
"chars=" + [UI3]::TypeScan($user)
Start-Sleep -Milliseconds 1500
Shot 'g1'
"done"
