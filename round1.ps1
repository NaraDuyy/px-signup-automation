"--- last 40 signup lines ---"
Get-Content 'C:\px-signup\ld_signup.log' -Tail 60 | Where-Object { $_ -match '=== start|exit=|RELAY_DEAD|signup_ok|STUCK|harvest=' } | Select-Object -Last 30
"--- tallies (this round, after 23:39) ---"
$lines = Get-Content 'C:\px-signup\ld_signup.log' | Where-Object { $_ -match '^23:[4-9][0-9]:' }
"starts=" + ($lines | Where-Object { $_ -match '=== start' }).Count
"relay_dead=" + ($lines | Where-Object { $_ -match 'RELAY_DEAD' }).Count
"ok=" + ($lines | Where-Object { $_ -match 'signup_ok=True' }).Count
"stuck=" + ($lines | Where-Object { $_ -match 'STUCK' }).Count
"--- sample exits ---"
$lines | Where-Object { $_ -match 'exit=' } | Select-Object -Last 8
