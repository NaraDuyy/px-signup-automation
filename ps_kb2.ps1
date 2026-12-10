$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui2.dll'
Add-Type -AssemblyName System.Drawing
. C:\px-signup\padcmd.ps1
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\kbtest.txt'
$lines = @()
try {
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 600
    $lines += (Pad UP UP UP wait0.8)
    Shot 'C:\px-signup\kb0.png'
    for ($i = 0; $i -lt 26; $i++) { [UI]::Key(0x08); Start-Sleep -Milliseconds 20 }
    Start-Sleep -Milliseconds 300
    foreach ($ch in 'DuyTest42'.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 70 }
    Start-Sleep -Milliseconds 500
    Shot 'C:\px-signup\kb1.png'
    $lines += "typed_probe"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
