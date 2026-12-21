"""o11_b.py — stage B: click Sign in on the landing page -> /login, screenshot."""
import random, time
import o11_common as C
import win32_input as w32
import human_input as hi

hwnd = C.attach()
print("hwnd", hwnd, C.title_of(hwnd)[:70], flush=True)
time.sleep(0.6)
# small human move before the click
hi.move_to(random.randint(900, 1050), random.randint(200, 320) + 87)
time.sleep(random.uniform(0.4, 0.9))
w32.click_at(1125, 131)          # "Sign in" button (new landing page)
print("clicked Sign in", flush=True)
time.sleep(random.uniform(5.5, 7.5))
print("title:", C.title_of(hwnd)[:80], flush=True)
C.shot("o11_login")
