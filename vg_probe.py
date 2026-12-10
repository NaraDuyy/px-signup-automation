import sys, time, traceback

out = r"C:\px-signup\vgp.txt"
lines = []
try:
    lines.append("python=" + sys.version.split()[0])
    import vgamepad as vg
    lines.append("vgamepad=" + getattr(vg, "__version__", "?"))
    pad = vg.VX360Gamepad()
    lines.append("pad created")
    time.sleep(1.5)
    pad.press_button(button=vg.XUSB_BUTTON.XUSB_GAMEPAD_A)
    pad.update()
    time.sleep(0.4)
    lines.append("A pressed")
    time.sleep(0.4)
    pad.release_button(button=vg.XUSB_BUTTON.XUSB_GAMEPAD_A)
    pad.update()
    time.sleep(0.4)
    lines.append("A released")
    pad.press_button(button=vg.XUSB_BUTTON.XUSB_GAMEPAD_DPAD_DOWN)
    pad.update()
    time.sleep(0.35)
    pad.release_button(button=vg.XUSB_BUTTON.XUSB_GAMEPAD_DPAD_DOWN)
    pad.update()
    lines.append("dpad tested")
    time.sleep(2.0)
    lines.append("held_open")
    time.sleep(8.0)
    lines.append("done")
except Exception as e:
    lines.append("ERR=" + repr(e))
    lines.append(traceback.format_exc())
with open(out, "w") as f:
    f.write("\n".join(lines))
