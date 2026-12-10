# padcmd.ps1 -- talk to vg_srv.py over TCP with no child process (no console stealing).
# Usage:  . C:\px-signup\padcmd.ps1 ;  Pad A DOWN DOWN UP
# Ops: A B X Y | UP DOWN LEFT RIGHT | UP3 DOWN5 | wait1.5 | stick-1 stick1 | ping

$script:PadHost = '127.0.0.1'
$script:PadPort = 9999

function Pad-Send([string]$json) {
    $c = New-Object System.Net.Sockets.TcpClient
    $c.Connect($script:PadHost, $script:PadPort)
    $s = $c.GetStream()
    $bytes = [Text.Encoding]::ASCII.GetBytes($json + "`n")
    $s.Write($bytes, 0, $bytes.Length)
    $s.Flush()
    $sr = New-Object System.IO.StreamReader($s)
    $resp = $sr.ReadLine()
    $sr.Dispose(); $s.Dispose(); $c.Close()
    return $resp
}

function Pad {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Ops)
    $out = @()
    $btn = @('A', 'B', 'X', 'Y')
    $dir = @('UP', 'DOWN', 'LEFT', 'RIGHT')
    foreach ($op in $Ops) {
        if ($btn -contains $op) { $out += Pad-Send ('{"tap":"' + $op + '"}') }
        elseif ($dir -contains $op) { $out += Pad-Send ('{"dpad":"' + $op + '","n":1}') }
        elseif ($op -match '^(UP|DOWN|LEFT|RIGHT)(\d+)$') { $out += Pad-Send ('{"dpad":"' + $Matches[1] + '","n":' + $Matches[2] + '}') }
        elseif ($op -match '^wait([\d\.]+)$') { Start-Sleep -Milliseconds ([int]([double]$Matches[1] * 1000)); $out += 'waited' }
        elseif ($op -eq 'stick-1') { $out += Pad-Send '{"stick":[0.0,-1.0],"sec":0.45}' }
        elseif ($op -eq 'stick1') { $out += Pad-Send '{"stick":[0.0,1.0],"sec":0.45}' }
        elseif ($op -eq 'ping') { $out += Pad-Send '{"ping":true}' }
        else { $out += ('skip:' + $op) }
    }
    return $out
}
