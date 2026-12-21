"""o12_a.py — attempt #2: fresh profile organic12 via relay 8903, dwell on home, screenshot."""
import ctypes, random, subprocess, sys, time
from ctypes import wintypes

sys.path.insert(0, r"C:\Users\ADMIN\rbxwv2")
sys.path.insert(0, r"C:\Users\ADMIN\rbxwv2\w5")
import win32_input as w32
import human_input as hi
from PIL import ImageGrab

CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
PROFILE = r"C:\Users\ADMIN\rbxwv2\organic12"
PROXY = "127.0.0.1:8903"
UI = 87
u = ctypes.windll.user32
E = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)


def chrome_windows():
    out = []

    def cb(h, l):
        if u.IsWindowVisible(h):
            c = ctypes.create_unicode_buffer(128); u.GetClassNameW(h, c, 128)
            if c.value == "Chrome_WidgetWin_1":
                b = ctypes.create_unicode_buffer(256); u.GetWindowTextW(h, b, 256)
                r = wintypes.RECT(); u.GetWindowRect(h, ctypes.byref(r))
                if b.value.strip() and (r.right - r.left) > 1000:
                    out.append((h, b.value))
        return True

    u.EnumWindows(E(cb), 0)
    return out


def title_of(hwnd):
    b = ctypes.create_unicode_buffer(256); u.GetWindowTextW(hwnd, b, 256)
    return b.value


def main():
    before = {h for h, _ in chrome_windows()}
    subprocess.Popen([CHROME, f"--user-data-dir={PROFILE}", f"--proxy-server={PROXY}",
                      "--no-first-run", "--no-default-browser-check",
                      "--hide-crash-restore-bubble", "--window-size=1280,900",
                      "https://www.roblox.com/"])
    hwnd = None; t0 = time.time()
    while time.time() - t0 < 45:
        for h, t in chrome_windows():
            if h not in before:
                hwnd = h; break
        if hwnd:
            break
        time.sleep(0.5)
    print("hwnd", hwnd, "|", title_of(hwnd)[:60], flush=True)
    w32._HWND = hwnd
    w32._scale = 1.0
    time.sleep(8)
    if u.GetForegroundWindow() != hwnd:
        u.SetForegroundWindow(hwnd); time.sleep(0.4)
    print("fg", u.GetForegroundWindow() == hwnd, "| title:", title_of(hwnd)[:70], flush=True)
    print("client_origin", w32.client_origin(), flush=True)
    time.sleep(2)
    ImageGrab.grab().save(r"C:\Users\ADMIN\rbxwv2\o12_home.png")
    print("shot o12_home", flush=True)

    end = time.time() + random.uniform(46, 66)
    scrolled = False
    while time.time() < end:
        hi.move_to(random.randint(160, 1000), random.randint(120, 620) + UI)
        time.sleep(random.uniform(1.1, 4.2))
        if not scrolled and time.time() > t0 + 26:
            hi.wheel_human(-2); time.sleep(random.uniform(1.5, 3.0)); hi.wheel_human(2)
            scrolled = True
            time.sleep(random.uniform(0.8, 1.8))
    ImageGrab.grab().save(r"C:\Users\ADMIN\rbxwv2\o12_preclick.png")
    print("shot o12_preclick; title:", title_of(hwnd)[:70], flush=True)


if __name__ == "__main__":
    main()
