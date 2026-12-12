"""Real OS-level input into an LDPlayer window (SendInput).

PX scores injected input (adb / CDP) as synthetic; this drives the emulator
window with the same Win32 path the browser repo used (win32_input.py).

Command file : C:\\px-signup\\input_cmd.txt   JSON {"op": "...", ...}
Result file  : C:\\px-signup\\input_res.txt

ops:
  list                              -> enumerate visible windows
  hold  {idx, gx, gy, ms}           -> press and hold with micro-jitter
  click {idx, gx, gy}
  type  {text}
Guest coords are in the app's 720x1280 space.
"""
import ctypes, json, random, sys, time
import ctypes.wintypes as w

u32 = ctypes.windll.user32
CMD = r"C:\px-signup\input_cmd.txt"
RES = r"C:\px-signup\input_res.txt"
GW, GH = 720, 1280


class RECT(ctypes.Structure):
    _fields_ = [("left", ctypes.c_long), ("top", ctypes.c_long),
                ("right", ctypes.c_long), ("bottom", ctypes.c_long)]


class POINT(ctypes.Structure):
    _fields_ = [("x", ctypes.c_long), ("y", ctypes.c_long)]


class MOUSEINPUT(ctypes.Structure):
    _fields_ = [("dx", ctypes.c_long), ("dy", ctypes.c_long),
                ("mouseData", ctypes.c_ulong), ("dwFlags", ctypes.c_ulong),
                ("time", ctypes.c_ulong), ("dwExtraInfo", ctypes.c_void_p)]


class KEYBDINPUT(ctypes.Structure):
    _fields_ = [("wVk", ctypes.c_ushort), ("wScan", ctypes.c_ushort),
                ("dwFlags", ctypes.c_ulong), ("time", ctypes.c_ulong),
                ("dwExtraInfo", ctypes.c_void_p)]


class _U(ctypes.Union):
    _fields_ = [("mi", MOUSEINPUT), ("ki", KEYBDINPUT)]


class INPUT(ctypes.Structure):
    _fields_ = [("type", ctypes.c_ulong), ("u", _U)]


def _send(inp):
    u32.SendInput(1, ctypes.byref(inp), ctypes.sizeof(inp))


def _mouse(dx, dy, flags):
    i = INPUT()
    i.type = 0
    i.u.mi = MOUSEINPUT(dx, dy, 0, flags, 0, None)
    _send(i)


def _key(vk, up=False):
    i = INPUT()
    i.type = 1
    i.u.ki = KEYBDINPUT(vk, 0, 0x0002 if up else 0, 0, None)
    _send(i)


def _char(ch):
    i = INPUT()
    i.type = 1
    i.u.ki = KEYBDINPUT(0, ord(ch), 0x0004, 0, None)
    _send(i)
    i = INPUT()
    i.type = 1
    i.u.ki = KEYBDINPUT(0, ord(ch), 0x0004 | 0x0002, 0, None)
    _send(i)


def list_windows():
    rows = []

    def cb(hwnd, _):
        if not u32.IsWindowVisible(hwnd):
            return True
        n = u32.GetWindowTextLengthW(hwnd)
        if n == 0:
            return True
        buf = ctypes.create_unicode_buffer(n + 1)
        u32.GetWindowTextW(hwnd, buf, n + 1)
        r = RECT()
        u32.GetClientRect(hwnd, ctypes.byref(r))
        pt = POINT(0, 0)
        u32.ClientToScreen(hwnd, ctypes.byref(pt))
        rows.append({"hwnd": hwnd, "title": buf.value,
                     "origin": [pt.x, pt.y], "size": [r.right, r.bottom]})
        return True

    u32.EnumWindows(ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p,
                                       ctypes.c_void_p)(cb), None)
    return rows


def find(idx):
    """Pick the emulator window whose title ends with -<idx> (LDPlayer-<idx>)."""
    rows = [r for r in list_windows()
            if any(k in r["title"].lower() for k in ("ldplayer", "leidian", "dnplayer"))]
    exact = [r for r in rows if r["title"].strip().endswith("-" + str(idx))]
    if exact:
        exact.sort(key=lambda r: r["size"][0] * r["size"][1], reverse=True)
        return exact[0]
    loose = [r for r in rows if str(idx) in r["title"]]
    loose.sort(key=lambda r: r["size"][0] * r["size"][1], reverse=True)
    return loose[0] if loose else None


def map_pt(win, gx, gy):
    cw, ch = win["size"]
    s = min(cw / GW, ch / GH)
    ox = (cw - GW * s) / 2
    oy = (ch - GH * s) / 2
    return int(win["origin"][0] + ox + gx * s), int(win["origin"][1] + oy + gy * s), round(s, 4)


def focus(hwnd):
    u32.ShowWindow(hwnd, 9)
    u32.SetForegroundWindow(hwnd)
    time.sleep(0.4)


def hold(win, gx, gy, ms):
    x, y, s = map_pt(win, gx, gy)
    focus(win["hwnd"])
    u32.SetCursorPos(x, y)
    time.sleep(random.uniform(0.08, 0.2))
    _mouse(0, 0, 0x0002)  # LEFTDOWN
    t0 = time.time()
    while (time.time() - t0) * 1000 < ms:
        u32.SetCursorPos(x + random.randint(-2, 2), y + random.randint(-2, 2))
        time.sleep(random.uniform(0.02, 0.05))
    _mouse(0, 0, 0x0004)  # LEFTUP
    return {"x": x, "y": y, "scale": s, "held_ms": int((time.time() - t0) * 1000)}


def click(win, gx, gy):
    x, y, s = map_pt(win, gx, gy)
    focus(win["hwnd"])
    tw = random.randint(60, 140)
    u32.SetCursorPos(x, y)
    time.sleep(random.uniform(0.05, 0.15))
    _mouse(0, 0, 0x0002)
    time.sleep(tw / 1000.0)
    _mouse(0, 0, 0x0004)
    return {"x": x, "y": y, "scale": s, "tap_ms": tw}


def type_text(text):
    for ch in text:
        if "a" <= ch.lower() <= "z" or ch.isdigit():
            vk = u32.VkKeyScanW(ord(ch)) & 0xFF
            _key(vk)
            time.sleep(0.012)
            _key(vk, up=True)
        else:
            _char(ch)
        time.sleep(random.uniform(0.03, 0.09))
    return {"typed": len(text)}


def main():
    cmd = json.loads(open(CMD, encoding="utf-8").read())
    op = cmd.get("op", "list")
    out = {"op": op, "pid_session": "?", "time": time.strftime("%H:%M:%S")}
    if op == "list":
        out["windows"] = [r for r in list_windows()
                          if any(k in r["title"].lower()
                                 for k in ("ldplayer", "leidian", "dnplayer"))][:30]
    else:
        win = find(cmd.get("idx", 17))
        if not win:
            out["error"] = "window not found"
        else:
            out["window"] = {"title": win["title"], "size": win["size"], "origin": win["origin"]}
            if op == "hold":
                out.update(hold(win, cmd["gx"], cmd["gy"], cmd.get("ms", 5000)))
            elif op == "click":
                out.update(click(win, cmd["gx"], cmd["gy"]))
            elif op == "type":
                focus(win["hwnd"])
                time.sleep(0.3)
                out.update(type_text(cmd["text"]))
    open(RES, "w", encoding="utf-8").write(json.dumps(out, indent=1))
    print(json.dumps(out)[:400])


if __name__ == "__main__":
    main()
