#!/bin/bash
# Read the full-stack baseline, then put hoang9 on residential-only lines and
# leave hoang10 as the control. One variable changes, on one host.
cd "C:/Users/ADMIN/Desktop/roblox-account-checker" || exit 1
SSH="timeout 240 ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=15 -i $HOME/.ssh/dedicated_ed25519"

sleep 780
echo "=== baseline $(date +%H:%M:%S)"
for h in 100.78.45.10 100.115.116.16; do
  echo "--- $h"
  $SSH ADMIN@$h 'cd C:\px-signup && "C:\Program Files\Python313\python.exe" buckets.py' 2>/dev/null | tr -d '\r' | grep -a "attempts=" | tail -2
done

echo "=== flip hoang9 -> RESIDENTIAL_ONLY=1 $(date +%H:%M:%S)"
$SSH ADMIN@100.78.45.10 'powershell -NoProfile -Command "Get-Process python,msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 5"' >/dev/null 2>&1
timeout 200 scp -q -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=15 -i ~/.ssh/dedicated_ed25519 run_cdp_live.py set_res.ps1 ADMIN@100.78.45.10:C:/px-signup/ && echo "  uploaded"
$SSH ADMIN@100.78.45.10 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\set_res.ps1 -On 1' 2>/dev/null | tr -d '\r' | grep -aE "launcher:|py="

sleep 1260
echo "=== arm result $(date +%H:%M:%S)  (hoang9 residential-only vs hoang10 control)"
for h in 100.78.45.10 100.115.116.16; do
  echo "--- $h"
  $SSH ADMIN@$h 'cd C:\px-signup && "C:\Program Files\Python313\python.exe" buckets.py' 2>/dev/null | tr -d '\r' | grep -a "attempts=" | tail -3
done
