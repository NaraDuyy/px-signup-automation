$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui2.dll'
Add-Type -AssemblyName System.Drawing
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\kbform3.txt'
$lines = @()
try {
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 700
    [UI]::Click(900, 163, 90)
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\kh1.png'
    foreach ($ch in '04/02/2009'.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 90 }
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\kh2.png'
    $lines += "typed_date_on_field"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
