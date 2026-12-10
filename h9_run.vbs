Set sh = CreateObject("WScript.Shell")
Dim exe
exe = """C:\Users\ADMIN\AppData\Local\Roblox\Versions\version-70bb79661b974de9\RobloxPlayerBeta.exe"""
sh.CurrentDirectory = "C:\Users\ADMIN\AppData\Local\Roblox\Versions\version-70bb79661b974de9"
sh.Run exe & " -app ""roblox-player:1+launchmode:signup""", 1, False
