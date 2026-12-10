"""Tiny client for vg_srv.py: python vg_cli.py <op> [<op> ...]

  A B X Y            tap that button
  UP DOWN LEFT RIGHT   one d-pad step
  up3 down3            three d-pad steps
  stick-1 / stick1     hold left stick down / up
  wait1.5              sleep 1.5 s
  a2                   press A with a 2 s hold
"""
import json
import socket
import sys
import time

BTN = {"A", "B", "X", "Y"}
DIRS = {"UP", "DOWN", "LEFT", "RIGHT"}


def send(sock, obj):
    sock.sendall((json.dumps(obj) + "\n").encode())
    resp = b""
    while not resp.endswith(b"\n"):
        chunk = sock.recv(4096)
        if not chunk:
            break
        resp += chunk
    return resp.decode().strip()


def main():
    ops = sys.argv[1:]
    s = socket.create_connection(("127.0.0.1", 9999), timeout=10)
    out = []
    for op in ops:
        if op in BTN:
            out.append(send(s, {"tap": op}))
        elif op in DIRS:
            out.append(send(s, {"dpad": op, "n": 1}))
        elif op[:-1] in DIRS and op[-1].isdigit():
            out.append(send(s, {"dpad": op[:-1], "n": int(op[-1])}))
        elif op.lower().startswith("stick"):
            val = -1.0 if op == "stick-1" else 1.0
            out.append(send(s, {"stick": [0.0, val], "sec": 0.5}))
        elif op.lower().startswith("wait"):
            sec = float(op[4:] or 1.0)
            time.sleep(sec)
            out.append("waited")
        elif op[:-1] in BTN and op[-1].isdigit():
            out.append(send(s, {"hold": op[:-1], "sec": float(op[-1])}))
        elif op == "ping":
            out.append(send(s, {"ping": True}))
        else:
            out.append("skip:" + op)
    print("\n".join(out))


if __name__ == "__main__":
    main()
