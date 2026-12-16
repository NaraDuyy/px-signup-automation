import os, sys
ser = sys.argv[1] if len(sys.argv) > 1 else "127.0.0.1:5557"
os.environ["AJ_SERIAL"] = ser
sys.path.insert(0, r"C:\px-signup")
import autojoin as aj
print("before:", aj.load_rot().get("host"), aj.dev_ip(), "hostip:", aj.host_ip(), flush=True)
ok = aj.rotate_vpn("manual-health")
print("RESULT", ok, aj.load_rot().get("host"), aj.load_rot().get("ip"), "ip now:", aj.dev_ip(), flush=True)
