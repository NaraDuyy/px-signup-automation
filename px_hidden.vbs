Set sh = CreateObject("WScript.Shell")
sh.Environment("PROCESS")("PROXY_POOL") = "C:\px-signup\proxy_roblox_ok.txt"
sh.Environment("PROCESS")("PROXY_LISTEN_HOST") = "0.0.0.0"
sh.Environment("PROCESS")("PROXY_LISTEN_PORT") = "8898"
sh.Run """C:\Program Files\Python313\python.exe"" -u C:\px-signup\proxy_up.py", 0, False
