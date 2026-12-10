import subprocess, sys, time, traceback

out = r"C:\px-signup\vgp.txt"
lines = []


def log(msg):
    lines.append(msg)
    with open(out, "w") as f:
        f.write("\n".join(lines))


try:
    log("python=" + sys.version.split()[0])
    import vgamepad as vg
    log("vgamepad=" + getattr(vg, "__version__", "?"))
    pad = vg.VX360Gamepad()
    log("pad created")
    time.sleep(3.0)
    p = subprocess.run(
        ["powershell", "-NoProfile", "-Command",
         "Get-PnpDevice -PresentOnly | Where-Object { $_.FriendlyName -match 'XBOX|Xbox|Gamepad|Controller for Windows' } | Select-Object Status,Class,FriendlyName | Format-Table -AutoSize | Out-String -Width 200"],
        capture_output=True, text=True)
    log("--- devices\n" + (p.stdout or "")[:1500])
    # send A
    pad.press_button(button=vg.XUSB_BUTTON.XUSB_GAMEPAD_A)
    pad.update()
    log("A down")
    time.sleep(0.25)
    pad.release_button(button=vg.XUSB_BUTTON.XUSB_GAMEPAD_A)
    pad.update()
    log("A up")
    time.sleep(1.0)
    log("holding pad 40s")
    for i in range(40):
        time.sleep(1.0)
        if i == 20:
            log("alive@20")
    log("done")
except Exception as e:
    log("ERR=" + repr(e))
    log(traceback.format_exc())
