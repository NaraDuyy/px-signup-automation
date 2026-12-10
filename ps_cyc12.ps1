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
$out = 'C:\px-signup\cyc12.txt'
$lines = @()
$rand = -join ((97..122) | Get-Random -Count 6 | ForEach-Object { [char]$_ })
$user = 'Duy' + $rand
$pw = 'Ply' + (-join ((65..90) + (97..122) + (48..57) | Get-Random -Count 8 | ForEach-Object { [char]$_ })) + 'k!9'
Set-Content -Path 'C:\px-signup\pending.txt' -Value ("user=$user`npw=$pw") -Encoding ascii
$lines += "user=$user"
try {
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    Start-Sleep -Seconds 3
    $lines += "pad_dropped fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 800
    Shot 'C:\px-signup\q0.png'
    [UI]::Click(900, 340, 90)
    Start-Sleep -Milliseconds 700
    foreach ($ch in $user.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 70 }
    Start-Sleep -Milliseconds 600
    Shot 'C:\px-signup\q1.png'
    [UI]::Click(900, 416, 90)
    Start-Sleep -Milliseconds 700
    foreach ($ch in $pw.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 70 }
    Start-Sleep -Milliseconds 600
    Shot 'C:\px-signup\q2.png'
    $lines += "typed_both"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
