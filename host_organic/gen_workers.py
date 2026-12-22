#!/usr/bin/env python3
"""Generate N wv2_cdp_159.py worker launchers (wNN.bat + run_multi.bat).

Same generator for the VM rig (base Z:, the guest's shared stage) and for a
bare host such as hoang9 (base C:\\wv2):

  python gen_workers.py --n 3  --base Z: --prof C:\\Users\\ADMIN\\vmc
  python gen_workers.py --n 20 --base C:\\wv2 --prof C:\\wv2\\prof \\
      --py "C:\\Program Files\\Python313\\python.exe" \\
      --chrome "C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe" \\
      --stagger 10

Writes <base>\\pw\\w01.bat..wNN.bat and <base>\\pw\\run_multi.bat.

Each worker i (0-based) gets its own CDP port (--cdp0 + i), relay port
(--relay0 + i), tag wNN-, JSONL + stdout log, Chrome profile (--prof\\wNN),
and --mod N --rem i so it walks the proxy lines with index % N == i.
"""
import argparse
import os


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--n", type=int, required=True, help="number of workers")
    ap.add_argument("--base", required=True, help="root that holds pw\\ and logs\\ (e.g. Z: or C:\\wv2)")
    ap.add_argument("--py", default=r"C:\Users\ADMIN\AppData\Local\Programs\Python\Python313\python.exe")
    ap.add_argument("--chrome", default=r"C:\Users\ADMIN\gc159\Chrome\Application\chrome.exe")
    ap.add_argument("--prof", default=None, help="Chrome profile root (default <base>\\prof)")
    ap.add_argument("--cdp0", type=int, default=9225)
    ap.add_argument("--relay0", type=int, default=8913)
    ap.add_argument("--stagger", type=int, default=10, help="seconds between worker starts")
    ap.add_argument("--attempts", type=int, default=100)
    ap.add_argument("--render-wait", default="35")
    ap.add_argument("--signin-wait", default="25")
    ap.add_argument("--createone-wait", default="15")
    a = ap.parse_args()

    base = a.base.rstrip("\\/")
    pw = os.path.join(base, "pw")
    logs = os.path.join(base, "logs")
    prof = a.prof or os.path.join(base, "prof")
    script = os.path.join(pw, "wv2_cdp_159.py")
    os.makedirs(pw, exist_ok=True)
    os.makedirs(logs, exist_ok=True)

    def w(path, lines):
        with open(path, "w", encoding="ascii", newline="\r\n") as fh:
            fh.write("\n".join(lines) + "\n")

    names = []
    for i in range(a.n):
        tag = "w%02d" % (i + 1)
        names.append(tag)
        body = [
            "@echo off",
            "set WV2_CDP_PORT=%d" % (a.cdp0 + i),
            "set WV2_RELAY_PORT=%d" % (a.relay0 + i),
            "set WV2_TAGP=%s-" % tag,
            "set WV2_JSONL=%s" % os.path.join(logs, "wv2_multi_%s.jsonl" % tag),
            "set WV2_SHOTS=%s" % os.path.join(logs, "wv2multi"),
            "set WV2_RENDER_WAIT=%s" % a.render_wait,
            "set WV2_SIGNIN_WAIT=%s" % a.signin_wait,
            "set WV2_CREATEONE_WAIT=%s" % a.createone_wait,
            '"%s" "%s" --attempts %d --mod %d --rem %d >> "%s" 2>&1'
            % (a.py, script, a.attempts, a.n, i, os.path.join(logs, "wv2_%s.log" % tag)),
            "echo EXIT=%%ERRORLEVEL%% >> %s" % os.path.join(logs, "wv2_%s.log" % tag),
        ]
        w(os.path.join(pw, "%s.bat" % tag), body)

    run = [
        "@echo off",
        "cd /d %s" % pw,
        "set PYTHONIOENCODING=utf-8",
        "set PYTHONUNBUFFERED=1",
        "set WV2_CHROME=%s" % a.chrome,
        "set WV2_PROF_ROOT=%s" % prof,
        "set WV2_FAST=1",
        "set WV2_FAST_K=0.1",
    ]
    for i, tag in enumerate(names):
        run.append('start "%s" /b cmd /c "%s"' % (tag, os.path.join(pw, "%s.bat" % tag)))
        if i + 1 < len(names):
            run.append("ping -n %d 127.0.0.1 >nul" % (a.stagger + 1))
    run += [
        "echo MULTI_STARTED >> %s" % os.path.join(logs, "wv2_multi.log"),
        ":wait",
        "ping -n 20 127.0.0.1 >nul",
        'tasklist /fi "imagename eq python.exe" | find /i "python.exe" >nul && goto wait',
        "echo MULTI_DONE >> %s" % os.path.join(logs, "wv2_multi.log"),
    ]
    w(os.path.join(pw, "run_multi.bat"), run)
    print("generated %d workers in %s (stagger %ds)" % (a.n, pw, a.stagger))


if __name__ == "__main__":
    main()
