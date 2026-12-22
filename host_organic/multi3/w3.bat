@echo off
set WV2_CDP_PORT=9227
set WV2_RELAY_PORT=8915
set WV2_TAGP=w3-
set WV2_JSONL=Z:\logs\wv2_multi_w3.jsonl
set WV2_SHOTS=Z:\logs\wv2multi
set WV2_RENDER_WAIT=35
set WV2_SIGNIN_WAIT=25
set WV2_CREATEONE_WAIT=15
"C:/Users/ADMIN/AppData/Local/Programs/Python/Python313/python.exe" Z:\pw\wv2_cdp_159.py --attempts 100 --mod 3 --rem 2 >> Z:\logs\wv2_w3.log 2>&1
echo EXIT=%ERRORLEVEL% >> Z:\logs\wv2_w3.log
