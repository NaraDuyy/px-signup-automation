@echo off
cd /d C:\px-signup
if exist C:\px-signup\vaultproxies_key.txt (echo key_file=yes) else (echo key_file=NO)
"C:\Program Files\Python313\python.exe" C:\px-signup\vp_line.py
