"""o12_g.py — click 'Add password' (submit), screenshot at 5 s and 15 s."""
import random, time
import o11_common as C
import win32_input as w32
import human_input as hi

hwnd = C.attach()
print("hwnd", hwnd, C.title_of(hwnd)[:70], flush=True)
C.ensure_fg(hwnd)
time.sleep(0.4)
hi.move_to(random.randint(540, 620), random.randint(520, 560))
time.sleep(random.uniform(0.4, 0.8))
if C.u.GetForegroundWindow() != hwnd:
    C.ensure_fg(hwnd)
w32.click_at(600, 568)             # Add password
print("clicked Add password", flush=True)
time.sleep(5)
C.shot("o12_after5")
print("t+5 title:", C.title_of(hwnd)[:80], flush=True)
time.sleep(10)
C.shot("o12_after15")
print("t+15 title:", C.title_of(hwnd)[:80], flush=True)
