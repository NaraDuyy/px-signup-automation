$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
$out = 'C:\px-signup\compile3.txt'
$lines = @()
try {
    $lines += "dpi_note=compiling"
    Add-Type -Path 'C:\px-signup\ui3.cs' -OutputAssembly 'C:\px-signup\ui3.dll' -OutputType Library -ErrorAction Stop
    $lines += "compiled=" + (Test-Path 'C:\px-signup\ui3.dll')
    $lines += "size=" + (Get-Item 'C:\px-signup\ui3.dll').Length
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
