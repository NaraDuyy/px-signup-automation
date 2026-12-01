foreach ($n in 'px-rental-sync','px-rental-import','px-stocker-sync') {
    $t = Get-ScheduledTask -TaskName $n -ErrorAction SilentlyContinue
    if ($t) {
        "=== $n"
        "exec:    " + $t.Actions[0].Execute
        "args:    " + $t.Actions[0].Arguments
        "trigger: " + $t.Triggers[0].CimClass.CimClassName + " every " + $t.Triggers[0].Repetition.Interval
        "limit:   " + $t.Settings.ExecutionTimeLimit
        "user:    " + $t.Principal.UserId + " logon=" + $t.Principal.LogonType
    } else {
        "=== $n MISSING"
    }
}
