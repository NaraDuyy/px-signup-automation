import os, sys
os.environ["AJ_SERIAL"] = "127.0.0.1:5599"
sys.path.insert(0, r"C:\px-signup")
import autojoin as aj
calls = []
aj.rotate_vpn = lambda reason="": (calls.append(reason), True)[1]
for f in ["joined_world", "auth_fail", "joined_world", "joined_world", "gate_fail", "gate_fail"]:
    aj.maybe_rotate({"final": f})
print("rotate calls:", calls)
print("rot state:", aj.load_rot())
try:
    os.remove(aj._rot_path())
except Exception:
    pass
