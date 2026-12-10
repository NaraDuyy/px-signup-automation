$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui.dll'
Add-Type -AssemblyName System.Drawing
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\fill9.txt'
$lines = @()
try {
    $cred = Get-Content 'C:\px-signup\cred.txt' -Raw
    $name = ([regex]::Match($cred, 'name=(\S+)')).Groups[1].Value
    $pw = ([regex]::Match($cred, 'pass=(\S+)')).Groups[1].Value
    $lines += "name_len=" + $name.Length
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 700
    [UI]::Click(952, 290, 90)
    [UI]::HideConsoles() | Out-Null
    Start-Sleep -Milliseconds 500
    foreach ($ch in $name.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 60 }
    Start-Sleep -Milliseconds 500
    Shot 'C:\px-signup\x1.png'
    $lines += "user_typed"
    [UI]::Click(952, 382, 90)
    Start-Sleep -Milliseconds 500
    foreach ($ch in $pw.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 60 }
    Start-Sleep -Milliseconds 500
    Shot 'C:\px-signup\x2.png'
    $lines += "pw_typed"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
