$out = 'C:\px-signup\int_diag2.txt'
$lines = @()
$lines += (Get-Content 'C:\px-signup\int_diag.txt' -TotalCount 12)
$lines += '--- pnp problem ---'
foreach ($c in @('Mouse', 'Keyboard')) {
    Get-PnpDevice -Class $c -ErrorAction SilentlyContinue | ForEach-Object {
        $lines += ("class=" + $c + " name=" + $_.FriendlyName + " status=" + $_.Status + " problem=" + $_.Problem + " problemcode=" + $_.ProblemDescription + " inst=" + $_.InstanceId)
    }
}
$lines += '--- setupapi recent (mouse) ---'
$lines += (Get-Content 'C:\Windows\INF\setupapi.dev.log' -Tail 400 -ErrorAction SilentlyContinue | Select-String -Pattern 'keyboard.sys|mouse.sys|4d36e96f|PS/2|signature|0xC000|0xE000|ig03' | Select-Object -Last 25 | ForEach-Object { $_.Line })
$lines | Out-File $out -Encoding ascii
