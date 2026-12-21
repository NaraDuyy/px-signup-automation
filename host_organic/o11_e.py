"""o11_e.py — stage E: click Sign Up, wait, screenshot at 6 s and 20 s, print window title."""
import random, time
import o11_common as C
import win32_input as w32
import human_input as hi

hwnd = C.attach()
print("hwnd", hwnd, C.title_of(hwnd)[:70], flush=True)
hi.move_to(random.randint(650, 760), random.randint(560, 640))
time.sleep(random.uniform(0.4, 0.8))
w32.click_at(624, 745)          # Sign Up
print("clicked Sign Up", flush=True)
time.sleep(6)
C.shot("o11_after6")
print("t+6 title:", C.title_of(hwnd)[:80], flush=True)
time.sleep(14)
C.shot("o11_after20")
print("t+20 title:", C.title_of(hwnd)[:80], flush=True)
