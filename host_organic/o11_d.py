"""o11_d.py — stage D: fill the classic signup form with human_input v2 (no submit yet)."""
import os, random, time
import o11_common as C
import win32_input as w32
import human_input as hi

USERNAME = "HanaNeko_7331"
PASSWORD = os.environ.get("RBX_PASSWORD", "")   # password redacted from the repo

hwnd = C.attach()
print("hwnd", hwnd, C.title_of(hwnd)[:70], flush=True)

# short hesitation before touching anything
hi.move_to(random.randint(430, 560), random.randint(520, 600))
time.sleep(random.uniform(1.4, 2.8))

# --- username
w32.click_at(624, 405)
time.sleep(random.uniform(0.9, 1.8))
hi.type_human(USERNAME, style="normal", p_typo=0.05, max_typos=1, initial_pause=(0.6, 1.5))
time.sleep(random.uniform(0.9, 2.1))

# --- password
w32.click_at(624, 491)
time.sleep(random.uniform(0.8, 1.7))
hi.type_human(PASSWORD, style="password", p_typo=0.04, max_typos=1, initial_pause=(0.5, 1.3))
time.sleep(random.uniform(0.8, 1.6))

# --- birthday (native selects: click, type, Enter)
w32.click_at(500, 318)
time.sleep(random.uniform(0.7, 1.3))
hi.type_human("June", initial_pause=(0.15, 0.4))
hi.press_key_human(0x0D)
time.sleep(random.uniform(0.9, 1.5))

w32.click_at(638, 318)
time.sleep(random.uniform(0.7, 1.3))
hi.type_human("22", initial_pause=(0.15, 0.4))
hi.press_key_human(0x0D)
time.sleep(random.uniform(0.8, 1.4))

w32.click_at(763, 318)
time.sleep(random.uniform(0.7, 1.3))
hi.type_human("1994", initial_pause=(0.15, 0.4))
hi.press_key_human(0x0D)
time.sleep(random.uniform(0.9, 1.6))

# --- gender: Male (right button)
w32.click_at(729, 584)
time.sleep(random.uniform(1.3, 2.3))
hi.move_to(800, 640)
time.sleep(random.uniform(0.6, 1.2))
C.shot("o11_filled")
print("filled; waiting for review", flush=True)
