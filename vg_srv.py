"""Virtual Xbox 360 pad server for hoang10 (ViGEmBus + vgamepad).

Listens on 127.0.0.1:9999 for one JSON object per line, applies it to the pad,
replies with one JSON line. Keeps the pad alive for the life of the process.

Ops (one message may carry several):
  {"tap": "A"}                     press+release a button
  {"hold": "A", "sec": 0.3}        hold a button for sec seconds then release
  {"down": "A"} / {"up": "A"}      raw press / release
  {"dpad": "DOWN", "n": 3, "gap": 0.25}
  {"stick": [0.0, -1.0], "sec": 0.4}   left stick, -1..1
  {"trigger": {"left": 1.0}}       left/right trigger 0..1
  {"wait": 0.5}
  {"ping": true}
"""
import json
import socket
import sys
import threading
import time
import traceback

import vgamepad as vg

HOST, PORT = "127.0.0.1", 9999
LOG = r"C:\px-signup\vgsrv.log"

_print_lock = threading.Lock()


def log(msg):
    line = time.strftime("%H:%M:%S ") + str(msg)
    with _print_lock:
        with open(LOG, "a") as f:
            f.write(line + "\n")


pad = vg.VX360Gamepad()
B = vg.XUSB_BUTTON
BTN = {
    "A": B.XUSB_GAMEPAD_A,
    "B": B.XUSB_GAMEPAD_B,
    "X": B.XUSB_GAMEPAD_X,
    "Y": B.XUSB_GAMEPAD_Y,
    "UP": B.XUSB_GAMEPAD_DPAD_UP,
    "DOWN": B.XUSB_GAMEPAD_DPAD_DOWN,
    "LEFT": B.XUSB_GAMEPAD_DPAD_LEFT,
    "RIGHT": B.XUSB_GAMEPAD_DPAD_RIGHT,
    "LB": B.XUSB_GAMEPAD_LEFT_SHOULDER,
    "RB": B.XUSB_GAMEPAD_RIGHT_SHOULDER,
    "START": B.XUSB_GAMEPAD_START,
    "BACK": B.XUSB_GAMEPAD_BACK,
    "LS": B.XUSB_GAMEPAD_LEFT_THUMB,
    "RS": B.XUSB_GAMEPAD_RIGHT_THUMB,
}
log("pad created")


def apply(msg):
    done = []
    for key, val in msg.items():
        if key == "ping":
            done.append("pong")
        elif key == "tap":
            pad.press_button(button=BTN[val]); pad.update(); time.sleep(0.12)
            pad.release_button(button=BTN[val]); pad.update(); time.sleep(0.12)
            done.append("tap:" + val)
        elif key == "hold":
            sec = float(msg.get("sec", 0.3))
            pad.press_button(button=BTN[val]); pad.update(); time.sleep(sec)
            pad.release_button(button=BTN[val]); pad.update(); time.sleep(0.1)
            done.append("hold:%s:%s" % (val, sec))
        elif key == "down":
            pad.press_button(button=BTN[val]); pad.update(); done.append("down:" + val)
        elif key == "up":
            pad.release_button(button=BTN[val]); pad.update(); done.append("up:" + val)
        elif key == "dpad":
            n = int(msg.get("n", 1)); gap = float(msg.get("gap", 0.25))
            for _ in range(n):
                pad.press_button(button=BTN[val]); pad.update(); time.sleep(0.1)
                pad.release_button(button=BTN[val]); pad.update(); time.sleep(gap)
            done.append("dpad:%s:%d" % (val, n))
        elif key == "stick":
            x, y = float(val[0]), float(val[1]); sec = float(msg.get("sec", 0.4))
            pad.left_joystick_float(x_value_float=x, y_value_float=y); pad.update()
            time.sleep(sec)
            pad.left_joystick_float(x_value_float=0.0, y_value_float=0.0); pad.update()
            time.sleep(0.1)
            done.append("stick:%s,%s" % (x, y))
        elif key == "trigger":
            if "left" in val:
                pad.left_trigger_float(value_float=float(val["left"])); pad.update()
            if "right" in val:
                pad.right_trigger_float(value_float=float(val["right"])); pad.update()
            time.sleep(0.15)
            pad.left_trigger_float(value_float=0.0)
            pad.right_trigger_float(value_float=0.0); pad.update()
            done.append("trigger")
        elif key == "wait":
            time.sleep(float(val)); done.append("wait")
        else:
            done.append("skip:" + key)
    return done


def handle(conn):
    buf = b""
    while True:
        chunk = conn.recv(4096)
        if not chunk:
            break
        buf += chunk
        while b"\n" in buf:
            line, buf = buf.split(b"\n", 1)
            line = line.strip()
            if not line:
                continue
            try:
                msg = json.loads(line.decode("utf-8"))
                res = apply(msg)
                log("ok " + json.dumps(res))
                conn.sendall((json.dumps({"ok": True, "did": res}) + "\n").encode())
            except Exception as e:
                log("ERR " + repr(e))
                conn.sendall((json.dumps({"ok": False, "err": repr(e)}) + "\n").encode())
    conn.close()


def main():
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind((HOST, PORT))
    srv.listen(8)
    log("listening %s:%d" % (HOST, PORT))
    while True:
        conn, _ = srv.accept()
        threading.Thread(target=lambda c=conn: handle(c), daemon=True).start()


if __name__ == "__main__":
    try:
        main()
    except Exception as e:
        log("FATAL " + repr(e))
        log(traceback.format_exc())
        sys.exit(1)
