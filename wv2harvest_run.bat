@echo off
cd /d C:\Users\ADMIN\Desktop\roblox-account-checker
set WV2_SSH_KEY=C:\Windows\System32\config\systemprofile\.ssh\handoff_agent_ed25519
"C:\Users\ADMIN\AppData\Local\Programs\Python\Python313\python.exe" -u harvest_wv2.py >> wv2harvest.log 2>&1
