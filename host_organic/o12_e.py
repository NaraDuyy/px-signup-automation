"""o12_e.py — click Continue on wizard step 1, wait, screenshot step 2 (password)."""
import random, time
import o11_common as C
import win32_input as w32
import human_input as hi

hwnd = C.attach()
print("hwnd", hwnd, C.title_of(hwnd)[:70], flush=True)
C.ensure_fg(hwnd)
time.sleep(0.4)
hi.move_to(random.randint(560, 680), random.randint(560, 600))
time.sleep(random.uniform(0.4, 0.8))
if C.u.GetForegroundWindow() != hwnd:
    C.ensure_fg(hwnd)
w32.click_at(624, 636)            # Continue
print("clicked Continue", flush=True)
time.sleep(random.uniform(5.5, 7.5))
print("title:", C.title_of(hwnd)[:80], flush=True)
C.shot("o12_step2")
