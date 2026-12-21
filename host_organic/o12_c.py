"""o12_c.py — click 'Create one' on the new /login card, wait, screenshot."""
import random, time
import o11_common as C
import win32_input as w32
import human_input as hi

hwnd = C.attach()
print("hwnd", hwnd, C.title_of(hwnd)[:70], flush=True)
C.ensure_fg(hwnd)
time.sleep(0.3)
hi.move_to(640, 700 + 87)
time.sleep(random.uniform(0.4, 0.8))
print("fg before click:", C.u.GetForegroundWindow() == hwnd, flush=True)
if C.u.GetForegroundWindow() != hwnd:
    C.ensure_fg(hwnd)
w32.click_at(705, 769)           # "Create one"
print("clicked Create one", flush=True)
time.sleep(random.uniform(5.0, 7.0))
print("title:", C.title_of(hwnd)[:80], flush=True)
C.shot("o12_wizard")
