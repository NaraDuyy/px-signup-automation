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
$out = 'C:\px-signup\cyc13.txt'
$lines = @()
$pending = Get-Content 'C:\px-signup\pending.txt'
$user = ($pending | Where-Object { $_ -like 'user=*' }) -replace '^user=', ''
$pw = ($pending | Where-Object { $_ -like 'pw=*' }) -replace '^pw=', ''
$lines += "user=$user pw_len=" + $pw.Length
try {
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 700
    [UI]::Key(0x1B)
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\r0.png'
    [UI]::Key(0x09)
    Start-Sleep -Milliseconds 500
    foreach ($ch in $user.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 70 }
    Start-Sleep -Milliseconds 500
    Shot 'C:\px-signup\r1.png'
    [UI]::Key(0x09)
    Start-Sleep -Milliseconds 500
    foreach ($ch in $pw.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 70 }
    Start-Sleep -Milliseconds 600
    Shot 'C:\px-signup\r2.png'
    $lines += "typed"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
