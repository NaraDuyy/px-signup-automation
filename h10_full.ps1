$ErrorActionPreference = 'Continue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -Path 'C:\px-signup\wheel.dll'

$out = New-Object System.Collections.ArrayList
function L([string]$m) { [void]$out.Add($m) }

$user = 'duyvkhqpnz'
$pass = 'Kf7#mQz2Lp9w'

[void][UI3]::DpiAware()
$fg = [UI3]::Activate('WINDOWSCLIENT')
L ("fg=" + $fg)

function Shot([string]$path) {
  Add-Type -AssemblyName System.Drawing
  $b = New-Object System.Drawing.Bitmap 1920, 1080
  $g = [System.Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path)
  $g.Dispose(); $b.Dispose()
}

# 1. open the signup modal
[UI3]::ClickVD(674, 432, 90)
Start-Sleep -Milliseconds 3000
L 'opened'

# 2. birthday
[UI3]::ClickVD(674, 248, 90)
Start-Sleep -Milliseconds 1800
[WHL]::Wheel(844, 400, -30)
Start-Sleep -Milliseconds 1200
[UI3]::ClickVD(844, 400, 90)
Start-Sleep -Milliseconds 1800
L 'birthday attempted'
Shot 'C:\px-signup\shotA.png'

# 3. username
[UI3]::ClickVD(674, 320, 90)
Start-Sleep -Milliseconds 1000
L ("user=" + [UI3]::TypeScanUni($user))
Start-Sleep -Milliseconds 1400

# 4. password
[UI3]::ClickVD(674, 392, 90)
Start-Sleep -Milliseconds 1000
L ("pass=" + [UI3]::TypeScanUni($pass))
Start-Sleep -Milliseconds 1400

Shot 'C:\px-signup\shotB.png'
L 'done'
$out -join "`r`n" | Set-Content -Path 'C:\px-signup\full.txt' -Encoding UTF8
