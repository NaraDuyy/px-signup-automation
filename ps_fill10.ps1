$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui.dll'
Add-Type -AssemblyName System.Drawing
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
function ClearField {
  for ($i = 0; $i -lt 40; $i++) { [UI]::Key(0x08); Start-Sleep -Milliseconds 18 }
  for ($i = 0; $i -lt 40; $i++) { [UI]::Key(0x2E); Start-Sleep -Milliseconds 18 }
  Start-Sleep -Milliseconds 200
}
function TypeText([string]$t) {
  foreach ($ch in $t.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 60 }
  Start-Sleep -Milliseconds 400
}
$out = 'C:\px-signup\fill10.txt'
$lines = @()
try {
    $cred = Get-Content 'C:\px-signup\cred.txt' -Raw
    $name = ([regex]::Match($cred, 'name=(\S+)')).Groups[1].Value
    $pw = ([regex]::Match($cred, 'pass=(\S+)')).Groups[1].Value
    # username field center, password field center, create button center (1920x1080 screen)
    $ux = 952; $uy = 291
    $px = 952; $py = 425
    $bx = 952; $by = 610
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    [UI]::Click($ux, $uy, 90)
    [UI]::HideConsoles() | Out-Null
    Start-Sleep -Milliseconds 450
    ClearField
    Shot 'C:\px-signup\z1.png'
    TypeText $name
    Shot 'C:\px-signup\z2.png'
    $lines += "user_done"
    [UI]::Click($px, $py, 90)
    Start-Sleep -Milliseconds 450
    ClearField
    TypeText $pw
    Shot 'C:\px-signup\z3.png'
    $lines += "pw_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
