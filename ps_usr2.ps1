$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui.dll'
Add-Type -AssemblyName System.Drawing
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\usr2.txt'
$lines = @()
try {
    $cred = Get-Content 'C:\px-signup\cred.txt' -Raw
    $name = ([regex]::Match($cred, 'name=(\S+)')).Groups[1].Value
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 500
    # focus the password field (this click does land), then shift-tab up to username
    [UI]::Click(952, 425, 90)
    Start-Sleep -Milliseconds 400
    [UI]::HideConsoles() | Out-Null
    [UI]::ShiftTab()
    Start-Sleep -Milliseconds 500
    Shot 'C:\px-signup\zb1.png'
    [UI]::CtrlA()
    Start-Sleep -Milliseconds 200
    foreach ($ch in $name.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 70 }
    Start-Sleep -Milliseconds 600
    Shot 'C:\px-signup\zb2.png'
    $lines += "shift_tab_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
