for i, l in enumerate(open(r"C:\px-signup\nettify.txt", encoding="utf-8", errors="ignore"), 1):
    l = l.strip()
    if "@" not in l:
        continue
    cred, host = l.split("@", 1)
    user = cred.split(":")[0]
    print("%2d user=%s host=%s" % (i, user, host))
