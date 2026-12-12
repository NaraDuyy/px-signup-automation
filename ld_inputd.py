"""Serialised real-input daemon: processes C:\\px-signup\\q\\*.json in order.

One process owns the desktop's SendInput path (Win32 input is global), so 20
concurrent drivers queue their click/hold/type ops here instead of racing.
"""
import glob, json, os, time
import ld_input as li

Q = r"C:\px-signup\q"
LOG = r"C:\px-signup\ld_inputd.log"
os.makedirs(Q, exist_ok=True)


def log(m):
    with open(LOG, "a", encoding="utf-8") as fh:
        fh.write(time.strftime("%H:%M:%S ") + m + "\n")


log("daemon start pid=%d" % os.getpid())
while True:
    try:
        files = sorted(f for f in glob.glob(os.path.join(Q, "*.json"))
                       if not f.endswith(".res.json"))
    except Exception:
        files = []
    for f in files:
        try:
            cmd = json.load(open(f, encoding="utf-8"))
        except Exception:
            try:
                os.remove(f)
            except Exception:
                pass
            continue
        op = cmd.get("op")
        res = {"op": op, "t": time.strftime("%H:%M:%S")}
        try:
            win = li.find(cmd.get("idx", -1))
            if not win:
                res["error"] = "no_window"
            else:
                res["title"] = win["title"]
                if op == "click":
                    res.update(li.click(win, cmd["gx"], cmd["gy"]))
                elif op == "hold":
                    res.update(li.hold(win, cmd["gx"], cmd["gy"], cmd.get("ms", 5000)))
                elif op == "type":
                    li.focus(win["hwnd"])
                    res.update(li.type_text(cmd["text"]))
        except Exception as e:
            res["error"] = repr(e)
        try:
            open(f[:-5] + ".res.json", "w", encoding="utf-8").write(json.dumps(res))
            os.remove(f)
        except Exception:
            pass
        log(json.dumps(res)[:200])
    time.sleep(0.1)
