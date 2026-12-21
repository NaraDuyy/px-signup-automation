"""o12_b2.py — re-assert foreground just before the click, click Sign in, wait for /login."""
import random, time
import o11_common as C
import win32_input as w32
import human_input as hi

hwnd = C.attach()
print("hwnd", hwnd, C.title_of(hwnd)[:70], flush=True)
print("fg ok:", C.ensure_fg(hwnd), flush=True)
time.sleep(0.4)
hi.move_to(random.randint(900, 1050), random.randint(200, 320) + 87)
time.sleep(random.uniform(0.3, 0.6))
print("fg before click:", C.u.GetForegroundWindow() == hwnd, flush=True)
if C.u.GetForegroundWindow() != hwnd:
    C.ensure_fg(hwnd)
w32.click_at(1125, 131)          # "Sign in" button (landing page)
print("clicked Sign in", flush=True)
t0 = time.time()
while time.time() - t0 < 9:
    if "Log in" in C.title_of(hwnd):
        break
    time.sleep(0.3)
print("title:", C.title_of(hwnd)[:80], flush=True)
C.shot("o12_login2")
