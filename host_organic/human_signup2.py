"""human_signup2.py — full OS-human signup with human_input v2 (dwell/flight/rollover/
typos/hesitation + curved pointer), fresh profile organic10 via relay 8903."""
import ctypes
import os
import random
import subprocess
import sys
import time
from ctypes import wintypes

sys.path.insert(0, r"C:\Users\ADMIN\rbxwv2")
sys.path.insert(0, r"C:\Users\ADMIN\rbxwv2\w5")
import win32_input as w32
import human_input as hi
from PIL import ImageGrab

CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
PROFILE = r"C:\Users\ADMIN\rbxwv2\organic10"
PROXY = "127.0.0.1:8903"
UI = 87
USERNAME = "MikaNeko_4271"
PASSWORD = os.environ.get("RBX_PASSWORD", "")   # password redacted from the repo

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


def shot(tag):
    ImageGrab.grab().save(rf"C:\Users\ADMIN\rbxwv2\{tag}.png")
    print("shot", tag, flush=True)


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
    time.sleep(7)
    if u.GetForegroundWindow() != hwnd:
        u.SetForegroundWindow(hwnd); time.sleep(0.4)
    print("fg", u.GetForegroundWindow() == hwnd, "| title:", title_of(hwnd)[:60], flush=True)
    time.sleep(2)
    shot("o10_home")

    # --- human dwell on home: 48-72 s of pointer wandering + a scroll
    end = time.time() + random.uniform(48, 72)
    scrolled = False
    while time.time() < end:
        hi.move_to(random.randint(160, 980), random.randint(120, 600) + UI)
        time.sleep(random.uniform(1.1, 4.2))
        if not scrolled and time.time() > t0 + 30:
            hi.wheel_human(-2); time.sleep(random.uniform(1.5, 3.0)); hi.wheel_human(2)
            scrolled = True
            time.sleep(random.uniform(0.8, 1.8))

    # --- Sign In button (css 1091,45)
    hi.click_at(1091, 45 + UI)
    print("clicked Sign In", flush=True)
    time.sleep(random.uniform(5.5, 7.5))
    print("after login title:", title_of(hwnd)[:60], flush=True)
    shot("o10_login")

    # --- 'Sign Up' link on /login (w32 coords 721,719)
    hi.click_at(721, 719)
    print("clicked Sign Up link", flush=True)
    time.sleep(random.uniform(5.5, 7.5))
    print("after signup link title:", title_of(hwnd)[:60], flush=True)
    shot("o10_form")

    # --- create-account form: hesitate, then fill like a person
    time.sleep(random.uniform(1.8, 3.2))
    hi.click_at(624, 405)                     # username
    hi.type_human(USERNAME, style="normal", p_typo=0.05, initial_pause=(0.6, 1.5))
    time.sleep(random.uniform(0.9, 2.1))
    hi.click_at(624, 491)                     # password
    hi.type_human(PASSWORD, style="password", p_typo=0.04, initial_pause=(0.5, 1.3))
    time.sleep(random.uniform(0.8, 1.6))

    # birthday selects
    hi.click_at(500, 318); time.sleep(random.uniform(0.6, 1.1))
    hi.type_human("March", initial_pause=(0.15, 0.4)); hi.press_key_human(0x0D)
    time.sleep(random.uniform(0.8, 1.4))
    hi.click_at(638, 318); time.sleep(random.uniform(0.6, 1.1))
    hi.type_human("14", initial_pause=(0.15, 0.4)); hi.press_key_human(0x0D)
    time.sleep(random.uniform(0.7, 1.3))
    hi.click_at(763, 318); time.sleep(random.uniform(0.6, 1.1))
    hi.type_human("1995", initial_pause=(0.15, 0.4)); hi.press_key_human(0x0D)
    time.sleep(random.uniform(0.8, 1.5))

    hi.click_at(729, 584)                     # Male
    time.sleep(random.uniform(1.4, 2.4))
    hi.move_to(800, 640); time.sleep(random.uniform(0.6, 1.2))
    shot("o10_filled")
    hi.click_at(624, 745)                     # Sign Up
    print("clicked Sign Up", flush=True)

    time.sleep(5); shot("o10_after5")
    time.sleep(16); shot("o10_after21")
    print("final title:", title_of(hwnd)[:70], flush=True)


if __name__ == "__main__":
    main()
