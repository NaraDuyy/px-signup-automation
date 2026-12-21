"""o11_c.py — stage C: click the 'Sign Up' link on /login -> signup form, screenshot."""
import random, time
import o11_common as C
import win32_input as w32
import human_input as hi

hwnd = C.attach()
print("hwnd", hwnd, C.title_of(hwnd)[:70], flush=True)
time.sleep(0.5)
hi.move_to(620, 620 + 87)
time.sleep(random.uniform(0.4, 0.9))
w32.click_at(718, 719)            # "Sign Up" link under the login box
print("clicked Sign Up link", flush=True)
time.sleep(random.uniform(5.8, 7.8))
print("title:", C.title_of(hwnd)[:80], flush=True)
C.shot("o11_form")
