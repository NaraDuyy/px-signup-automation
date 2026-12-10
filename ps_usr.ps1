$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui.dll'
Add-Type -AssemblyName System.Drawing
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\usr.txt'
$lines = @()
try {
    $cred = Get-Content 'C:\px-signup\cred.txt' -Raw
    $name = ([regex]::Match($cred, 'name=(\S+)')).Groups[1].Value
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 500
    [UI]::Click(952, 291, 80)
    Start-Sleep -Milliseconds 400
    [UI]::Click(952, 291, 80)
    Start-Sleep -Milliseconds 250
    [UI]::Click(952, 291, 80)
    Start-Sleep -Milliseconds 350
    [UI]::HideConsoles() | Out-Null
    # select-all then type over it
    for ($i = 0; $i -lt 46; $i++) { [UI]::Key(0x08); Start-Sleep -Milliseconds 16 }
    Shot 'C:\px-signup\za1.png'
    foreach ($ch in $name.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 70 }
    Start-Sleep -Milliseconds 600
    Shot 'C:\px-signup\za2.png'
    $lines += "user_retry"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
