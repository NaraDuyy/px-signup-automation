import io
import sys

for a in sys.argv[1:]:
    i = int(a)
    p = r"C:\wv2\pw\w%02d.bat" % i
    s = io.open(p, encoding="ascii", newline="").read()
    if "WV2_GL" in s:
        print("already", p)
        continue
    s = s.replace("@echo off", "@echo off\r\nset WV2_GL=gpu", 1)
    io.open(p, "w", encoding="ascii", newline="").write(s)
    print("gpu flag added:", p)
