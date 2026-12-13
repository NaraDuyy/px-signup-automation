import struct, glob, os
for f in sorted(glob.glob(r"C:\px-signup\shots\os*.png")):
    try:
        d = open(f, "rb").read(33)
        w, h = struct.unpack(">II", d[16:24])
        print(os.path.basename(f), w, "x", h, os.path.getsize(f))
    except Exception as e:
        print(os.path.basename(f), "ERR", e)
