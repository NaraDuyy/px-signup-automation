"""o12_d.py — v2 wizard step 1: birthday (March 14 1995), username, Male. No Continue yet."""
import random, time
import o11_common as C
import win32_input as w32
import human_input as hi

USERNAME = "RinNeko_3810"

hwnd = C.attach()
print("hwnd", hwnd, C.title_of(hwnd)[:70], flush=True)


def gclick(x, y):
    if C.u.GetForegroundWindow() != hwnd:
        C.ensure_fg(hwnd); time.sleep(0.2)
    w32.click_at(x, y)


def gtype(text, **kw):
    if C.u.GetForegroundWindow() != hwnd:
        C.ensure_fg(hwnd); time.sleep(0.2)
    hi.type_human(text, **kw)


C.ensure_fg(hwnd)
time.sleep(random.uniform(1.0, 1.8))

# ---- Month: March
gclick(496, 413)
time.sleep(random.uniform(0.9, 1.5))
gclick(486, 540)
time.sleep(random.uniform(1.2, 1.9))

# ---- Day: scroll and 14
gclick(636, 413)
time.sleep(random.uniform(0.9, 1.4))
hi.move_to(620, 600)
time.sleep(0.3)
hi.wheel_human(-2)
time.sleep(random.uniform(0.6, 1.0))
gclick(604, 545)
time.sleep(random.uniform(1.2, 1.9))

# ---- Year: scroll and 1995
gclick(755, 413)
time.sleep(random.uniform(0.9, 1.4))
hi.move_to(752, 700)
time.sleep(0.3)
hi.wheel_human(-4)
time.sleep(random.uniform(0.6, 1.0))
gclick(736, 602)
time.sleep(random.uniform(1.2, 1.8))

# ---- Username
gclick(624, 497)
time.sleep(random.uniform(1.0, 1.8))
gtype(USERNAME, style="normal", p_typo=0.05, max_typos=1, initial_pause=(0.6, 1.4))
time.sleep(random.uniform(1.0, 2.0))

# ---- Gender: Male
gclick(577, 575)
time.sleep(random.uniform(1.2, 2.0))
hi.move_to(700, 620)
time.sleep(random.uniform(0.5, 0.9))
C.shot("o12_wiz_filled")
print("wizard step1 filled", flush=True)
