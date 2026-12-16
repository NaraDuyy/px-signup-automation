import os, sys
os.environ["AJ_SERIAL"] = "127.0.0.1:5555"
sys.path.insert(0, r"C:\px-signup")
import autojoin as aj
print("before rot:", aj.load_rot(), "ip:", aj.dev_ip(), "hostip:", aj.host_ip(), flush=True)
ok = aj.rotate_vpn("test")
print("RESULT", ok, aj.load_rot(), "ip now:", aj.dev_ip(), flush=True)
