# padcmd2.ps1 -- like padcmd.ps1 but every socket op has a timeout and never throws.
$script:PadHost = '127.0.0.1'
$script:PadPort = 9999

function Pad-Send([string]$json) {
    $c = New-Object System.Net.Sockets.TcpClient
    try {
        $iar = $c.BeginConnect($script:PadHost, $script:PadPort, $null, $null)
        if (-not $iar.AsyncWaitHandle.WaitOne(3000, $false)) { return 'CONNECT_TIMEOUT' }
        $c.EndConnect($iar)
        $c.ReceiveTimeout = 6000
        $s = $c.GetStream()
        $bytes = [Text.Encoding]::ASCII.GetBytes($json + "`n")
        $s.Write($bytes, 0, $bytes.Length)
        $s.Flush()
        $buf = New-Object byte[] 512
        $n = $s.Read($buf, 0, 512)
        if ($n -le 0) { return 'NO_RESPONSE' }
        return ([Text.Encoding]::ASCII.GetString($buf, 0, $n)).Trim()
    } catch {
        return 'ERR:' + $_.Exception.Message
    } finally {
        try { $c.Close() } catch {}
    }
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
        elseif ($op -eq 'ping') { $out += Pad-Send '{"ping":true}' }
        else { $out += ('skip:' + $op) }
    }
    return $out
}
