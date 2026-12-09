#!/bin/bash
# Deploy the current build to both hosts and switch both to VaultProxies-only
# at maximum window count. Verified stop -> upload -> hash check -> configure.
cd "C:/Users/ADMIN/Desktop/roblox-account-checker" || exit 1
SSH="timeout 240 ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=15 -i $HOME/.ssh/dedicated_ed25519"
LOCAL=$(md5sum run_cdp_live.py | cut -d' ' -f1)
echo "local run_cdp_live.py=$LOCAL"
for h in 100.78.45.10 100.115.116.16; do
  echo "=== $h"
  $SSH ADMIN@$h 'powershell -NoProfile -Command "Get-Process python,msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 6"' >/dev/null 2>&1
  timeout 300 scp -q -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=15 -i ~/.ssh/dedicated_ed25519 \
      run_cdp_live.py stealth_driver.py webview2_host.py fingerprint.py clean_restart.ps1 configure.ps1 \
      ADMIN@$h:C:/px-signup/ && echo "  uploaded"
  $SSH ADMIN@$h 'powershell -NoProfile -Command "(Get-FileHash C:\px-signup\run_cdp_live.py -Algorithm MD5).Hash.ToLower()"' 2>/dev/null | tr -d '\r' | grep -aE "^[0-9a-f]{32}" | sed 's/^/  remote=/'
  $SSH ADMIN@$h 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\configure.ps1 -Provider vaultproxies -Win 36 -Deadline 120' 2>/dev/null | tr -d '\r' | grep -aE "POOL_PROVIDER|RESIDENTIAL_ONLY|--windows|ATTEMPT_DEADLINE|stopped:|started:"
done
