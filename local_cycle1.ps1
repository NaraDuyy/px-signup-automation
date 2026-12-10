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
function FgOk {
  $rdp = [UI3]::FindWindowByClass('TscShellContainerClass')
  $fg = [UI3]::GetForegroundWindow()
  return ($rdp -ne [IntPtr]::Zero -and $rdp -eq $fg)
}
[UI3]::DpiAware() | Out-Null
$rdp = [UI3]::FindWindowByClass('TscShellContainerClass')
"rdp_hwnd=$rdp"
"act=" + [UI3]::Activate('TscShellContainerClass')
Start-Sleep -Milliseconds 700
if (-not (FgOk)) { "ABORT: rdp not foreground"; exit 1 }
[UI3]::ClickVD(960, 462, 90) | Out-Null
Start-Sleep -Milliseconds 900
[UI3]::ClickVD(960, 462, 90) | Out-Null
Start-Sleep -Seconds 3
Shot 'f1'
"form"
if (-not (FgOk)) { "ABORT after form" ; exit 1 }
[UI3]::ClickVD(960, 215, 90) | Out-Null
Start-Sleep -Milliseconds 1700
[UI3]::ClickVD(960, 606, 90) | Out-Null
Start-Sleep -Milliseconds 1900
[UI3]::ClickVD(330, 900, 80) | Out-Null
Start-Sleep -Milliseconds 900
Shot 'f2'
"birthday"
$rand = -join ((97..122) | Get-Random -Count 6 | ForEach-Object { [char]$_ })
$user = 'Duy' + $rand
$pw = 'Ply' + (-join ((65..90) + (97..122) + (48..57) | Get-Random -Count 8 | ForEach-Object { [char]$_ })) + 'k!9'
[IO.File]::WriteAllText("$SCR\creds.txt", "user=$user`npw=$pw")
"user=$user pw_len=$($pw.Length)"
[UI3]::ClickVD(1150, 297, 90) | Out-Null
Start-Sleep -Milliseconds 800
"chars_u=" + [UI3]::TypeScan($user)
Start-Sleep -Milliseconds 800
Shot 'f3'
[UI3]::ClickVD(1000, 397, 90) | Out-Null
Start-Sleep -Milliseconds 800
"chars_p=" + [UI3]::TypeScan($pw)
Start-Sleep -Milliseconds 900
Shot 'f4'
"typed"
