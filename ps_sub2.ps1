$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui2.dll'
Add-Type -AssemblyName System.Drawing
function Shot([string]$path) {
  [UI]::HideConsoles() | Out-Null
  Start-Sleep -Milliseconds 200
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\sub2.txt'
$lines = @()
$rand = -join ((48..57) + (97..122) | Get-Random -Count 6 | ForEach-Object { [char]$_ })
$user = 'Duy' + $rand
$pw = 'Ply' + (-join ((65..90) + (97..122) + (48..57) | Get-Random -Count 8 | ForEach-Object { [char]$_ })) + 'k!9'
$lines += "user=$user"
Set-Content -Path 'C:\px-signup\pending.txt' -Value ("user=" + $user) -Encoding ascii
try {
    Get-Process cmd -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 600
    [UI]::Click(1080, 726, 90)
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\e0.png'
    [UI]::Click(900, 340, 90)
    Start-Sleep -Milliseconds 500
    [UI]::CtrlA()
    Start-Sleep -Milliseconds 150
    foreach ($ch in $user.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 70 }
    Start-Sleep -Milliseconds 400
    [UI]::Click(900, 415, 90)
    Start-Sleep -Milliseconds 500
    [UI]::CtrlA()
    Start-Sleep -Milliseconds 150
    foreach ($ch in $pw.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 70 }
    Start-Sleep -Milliseconds 500
    Shot 'C:\px-signup\e1.png'
    $lines += "typed_user_pw"
    [UI]::Click(900, 600, 90)
    Start-Sleep -Seconds 9
    Shot 'C:\px-signup\e2.png'
    $lines += "submitted"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
