foreach ($base in 'HKCU:\Software\XuanZhi9', 'HKCU:\Software\XuanZhi', 'HKLM:\SOFTWARE\WOW6432Node\XuanZhi9') {
    if (Test-Path $base) {
        "=== $base ==="
        Get-ChildItem $base -Recurse -ErrorAction SilentlyContinue | Select-Object -First 10 | ForEach-Object { "KEY " + $_.Name }
        Get-ItemProperty $base -ErrorAction SilentlyContinue | Format-List | Out-String | ForEach-Object { $_.Trim() }
    } else { "no $base" }
}
"--- search values mentioning resolution/width ---"
foreach ($base in 'HKCU:\Software\XuanZhi9') {
    if (Test-Path $base) {
        Get-ChildItem $base -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
            $k = $_
            $props = Get-ItemProperty $k.PSPath -ErrorAction SilentlyContinue
            foreach ($p in $props.PSObject.Properties) {
                if ($p.Name -match 'width|height|resolution|dpi|density') { "$($k.Name) :: $($p.Name)=$($p.Value)" }
            }
        }
    }
}
