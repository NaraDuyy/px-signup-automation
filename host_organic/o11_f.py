"""o11_f.py — dismiss the Save password bubble, then retry the Sign Up click."""
import random, time
import o11_common as C
import win32_input as w32
import human_input as hi

hwnd = C.attach()
print("hwnd", hwnd, C.title_of(hwnd)[:70], flush=True)
w32.click_at(1121, 375)        # "No thanks"
print("clicked No thanks", flush=True)
time.sleep(1.2)
C.shot("o11_nothanks")

hi.move_to(random.randint(560, 700), random.randint(600, 660))
time.sleep(random.uniform(0.5, 0.9))
w32.click_at(624, 745)         # Sign Up again
print("clicked Sign Up again", flush=True)
time.sleep(6)
C.shot("o11_retry6")
print("title:", C.title_of(hwnd)[:80], flush=True)
