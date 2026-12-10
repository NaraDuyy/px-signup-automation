"""Drive a VirtualBox guest at the hardware level: PS/2 scancodes, guest exec, screenshots.

Hardware keyboard injection (controlvm keyboardputscancode) bypasses every user-mode
input filter: the guest's PS/2 controller raises real interrupts, so a page that drops
SendInput/SendKeys events still receives these.
"""
import subprocess, time, os

VBM = r"C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
VM = "rbx1"
GUEST_USER = "ADMIN"
GUEST_PW = "RbxLab#2026"
SHOT_DIR = r"C:\Users\ADMIN\AppData\Local\hermes\cache\scratch"

SCAN = {
    '1': 0x02, '2': 0x03, '3': 0x04, '4': 0x05, '5': 0x06, '6': 0x07, '7': 0x08,
    '8': 0x09, '9': 0x0a, '0': 0x0b, '-': 0x0c, '=': 0x0d,
    'q': 0x10, 'w': 0x11, 'e': 0x12, 'r': 0x13, 't': 0x14, 'y': 0x15, 'u': 0x16,
    'i': 0x17, 'o': 0x18, 'p': 0x19, '[': 0x1a, ']': 0x1b, '\\': 0x2b,
    'a': 0x1e, 's': 0x1f, 'd': 0x20, 'f': 0x21, 'g': 0x22, 'h': 0x23, 'j': 0x24,
    'k': 0x25, 'l': 0x26, ';': 0x27, "'": 0x28, '`': 0x29,
    'z': 0x2c, 'x': 0x2d, 'c': 0x2e, 'v': 0x2f, 'b': 0x30, 'n': 0x31, 'm': 0x32,
    ',': 0x33, '.': 0x34, '/': 0x35, ' ': 0x39, '\n': 0x1c, '\t': 0x0f, '\b': 0x0e,
}
SHIFTED = {
    '!': '1', '@': '2', '#': '3', '$': '4', '%': '5', '^': '6', '&': '7', '*': '8',
    '(': '9', ')': '0', '_': '-', '+': '=', '{': '[', '}': ']', '|': '\\',
    ':': ';', '"': "'", '~': '`', '<': ',', '>': '.', '?': '/',
}
LSHIFT, LSHIFT_UP = 0x2a, 0xaa


def _run(args, timeout=120):
    p = subprocess.run(args, capture_output=True, text=True, timeout=timeout, errors="replace")
    return p.returncode, (p.stdout or "") + (p.stderr or "")


def keycodes(text):
    """Translate text into a flat list of make/break scan bytes."""
    out = []
    for ch in text:
        if ch in SHIFTED:
            base = SHIFTED[ch]
            out += [LSHIFT, SCAN[base], SCAN[base] | 0x80, LSHIFT_UP]
        elif ch.isupper() and ch.lower() in SCAN:
            out += [LSHIFT, SCAN[ch.lower()], SCAN[ch.lower()] | 0x80, LSHIFT_UP]
        elif ch in SCAN:
            k = SCAN[ch]
            out += [k, k | 0x80]
        else:
            raise ValueError(f"no scancode for {ch!r}")
    return out


def type_text(text, per_key=0.012):
    """Send text as real PS/2 scancodes, in small batches with a pause between keys."""
    codes = keycodes(text)
    # one batch per keypress so the guest's typematic/queue never overruns
    for i in range(0, len(codes), 2):
        pair = codes[i:i + 2]
        rc, out = _run([VBM, "controlvm", VM, "keyboardputscancode"] +
                       [f"{b:02x}" for b in pair])
        if rc != 0:
            return False, out.strip()
        time.sleep(per_key)
    return True, f"sent {len(text)} chars"


def key(name):
    """Press a named key once."""
    special = {"enter": "\n", "tab": "\t", "backspace": "\b", "space": " "}
    return type_text(special[name])


def combo(*names):
    """Hold modifiers, press a key, release in reverse (e.g. ctrl+a)."""
    maps = {"ctrl": 0x1d, "alt": 0x38, "shift": LSHIFT}
    ups = {"ctrl": 0x9d, "alt": 0xb8, "shift": LSHIFT_UP}
    seq = []
    for m in names[:-1]:
        seq.append(maps[m])
    last = names[-1]
    k = SCAN.get(last) or {"enter": 0x1c, "tab": 0x0f, "backspace": 0x0e, "a": 0x1e,
                           "c": 0x2e, "v": 0x2f, "x": 0x2d}.get(last)
    seq += [k, k | 0x80]
    for m in reversed(names[:-1]):
        seq.append(ups[m])
    rc, out = _run([VBM, "controlvm", VM, "keyboardputscancode"] + [f"{b:02x}" for b in seq])
    return rc == 0, out.strip()


def shot(tag):
    path = os.path.join(SHOT_DIR, f"{tag}.png")
    rc, out = _run([VBM, "controlvm", VM, "screenshotpng", path])
    return path if rc == 0 else f"ERR {out.strip()}"


def guest(cmd, timeout=120):
    """Run a command inside the guest through the Guest Additions service."""
    rc, out = _run([VBM, "guestcontrol", VM, "run", "--exe", "C:\\Windows\\System32\\cmd.exe",
                    "--username", GUEST_USER, "--password", GUEST_PW,
                    "--wait-stdout", "--wait-stderr", "--timeout", "60000",
                    "--", "/c", cmd], timeout=timeout)
    return rc, out


def guest_ps(script, timeout=120):
    """Run PowerShell code inside the guest (single line)."""
    return guest(f'powershell -NoProfile -ExecutionPolicy Bypass -Command "{script}"', timeout)


def guest_ps_b64(script, timeout=180):
    """Run PowerShell inside the guest via -EncodedCommand (no quoting issues)."""
    import base64
    enc = base64.b64encode(script.encode("utf-16-le")).decode()
    return guest("powershell -NoProfile -EncodedCommand " + enc, timeout)


def status():
    rc, out = _run([VBM, "guestcontrol", VM, "run", "--exe", "C:\\Windows\\System32\\cmd.exe",
                    "--username", GUEST_USER, "--password", GUEST_PW,
                    "--wait-stdout", "--timeout", "20000", "--", "/c", "echo ready"])
    return "up" if rc == 0 and "ready" in out else f"down: {out.strip()[:120]}"


if __name__ == "__main__":
    import sys
    if len(sys.argv) > 1 and sys.argv[1] == "type":
        print(type_text(" ".join(sys.argv[2:])))
    elif len(sys.argv) > 1 and sys.argv[1] == "shot":
        print(shot(sys.argv[2] if len(sys.argv) > 2 else "vbshot"))
    elif len(sys.argv) > 1 and sys.argv[1] == "status":
        print(status())
    else:
        print("usage: vbx.py type <text> | shot <tag> | status")
