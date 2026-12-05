#!/bin/bash
SSH="timeout 240 ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=15 -i $HOME/.ssh/dedicated_ed25519"
for h in 100.78.45.10 100.115.116.16; do
  echo "=== $h"
  $SSH ADMIN@$h 'powershell -NoProfile -Command "$s=(Select-String -Path C:\px-signup\*host*.log -Pattern \"pre-nav fingerprint set\" | Measure-Object).Count; $f=(Select-String -Path C:\px-signup\*host*.log -Pattern \"pre-nav fingerprint failed\" | Measure-Object).Count; Write-Output (\"set=\" + $s + \" failed=\" + $f)"' 2>/dev/null | tr -d '\r' | grep -a "set="
  $SSH ADMIN@$h 'powershell -NoProfile -Command "Select-String -Path C:\px-signup\*host*.log -Pattern pre-nav | Select-Object -Last 2 | ForEach-Object { $_.Line }"' 2>/dev/null | tr -d '\r' | grep -a "pre-nav"
  $SSH ADMIN@$h '"C:\Program Files\Python313\python.exe" C:\px-signup\stealth_mix.py' 2>/dev/null | tr -d '\r' | grep -aE "^raw|^\[9" | head -6
done
