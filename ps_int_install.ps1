$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\int_install.txt'
$lines = @()
try {
    $zip = 'C:\px-signup\Interception.zip'
    $dst = 'C:\px-signup\Int'
    if (Test-Path $dst) { Remove-Item $dst -Recurse -Force }
    Expand-Archive -LiteralPath $zip -DestinationPath 'C:\px-signup\Intx' -Force
    $src = Join-Path 'C:\px-signup\Intx' 'Interception'
    Move-Item $src $dst -Force
    $lines += "extracted=" + (Test-Path (Join-Path $dst 'command line installer\install-interception.exe'))
    $inst = Join-Path $dst 'command line installer\install-interception.exe'
    $lines += "admin=" + ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    $p = Start-Process -FilePath $inst -ArgumentList '/install' -Wait -PassThru -NoNewWindow -RedirectStandardOutput 'C:\px-signup\int_out.txt' -RedirectStandardError 'C:\px-signup\int_err.txt'
    $lines += "exit=" + $p.ExitCode
    if (Test-Path 'C:\px-signup\int_out.txt') { $lines += 'STDOUT:'; $lines += (Get-Content 'C:\px-signup\int_out.txt' -Tail 20) }
    if (Test-Path 'C:\px-signup\int_err.txt') { $lines += 'STDERR:'; $lines += (Get-Content 'C:\px-signup\int_err.txt' -Tail 20) }
    $k = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4D36E96B-E325-11CE-BFC1-08002BE10318}' -Name UpperFilters -ErrorAction SilentlyContinue).UpperFilters
    $lines += "kbd_upper=" + ($k -join ',')
    $m = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4D36E96F-E325-11CE-BFC1-08002BE10318}' -Name UpperFilters -ErrorAction SilentlyContinue).UpperFilters
    $lines += "mouse_upper=" + ($m -join ',')
    $svc = Get-Service -Name 'interception' -ErrorAction SilentlyContinue
    $lines += "svc=" + $(if ($svc) { $svc.Status } else { 'none' })
    $lines += "dll=" + (Test-Path (Join-Path $dst 'library\x64\interception.dll'))
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
