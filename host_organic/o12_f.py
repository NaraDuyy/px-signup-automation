"""o12_f.py — wizard step 2: type the password with human_input; no submit yet."""
import os, random, time
import o11_common as C
import win32_input as w32
import human_input as hi

PASSWORD = os.environ.get("RBX_PASSWORD", "")   # password redacted from the repo

hwnd = C.attach()
print("hwnd", hwnd, C.title_of(hwnd)[:70], flush=True)
C.ensure_fg(hwnd)
time.sleep(0.4)
hi.move_to(560, 520)
time.sleep(random.uniform(0.4, 0.8))
if C.u.GetForegroundWindow() != hwnd:
    C.ensure_fg(hwnd)
w32.click_at(625, 450)             # password input
time.sleep(random.uniform(0.9, 1.6))
if C.u.GetForegroundWindow() != hwnd:
    C.ensure_fg(hwnd); time.sleep(0.2)
hi.type_human(PASSWORD, style="password", p_typo=0.04, max_typos=1, initial_pause=(0.5, 1.2))
time.sleep(random.uniform(0.8, 1.5))
hi.move_to(600, 520)
C.shot("o12_pw_typed")
print("password typed", flush=True)
