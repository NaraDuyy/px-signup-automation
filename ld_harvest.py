import sqlite3, sys, os

user = sys.argv[1]
db = r"C:\px-signup\awdata\Default\Cookies"
if not os.path.exists(db):
    print("NO_DB")
    sys.exit(2)
con = sqlite3.connect(db)
row = con.execute(
    "select value from cookies where name='.ROBLOSECURITY' and host_key='.roblox.com'"
).fetchone()
if not row or not row[0]:
    print("NO_COOKIE")
    sys.exit(3)
val = row[0]
with open(r"C:\px-signup\ld_cookies.txt", "a", encoding="utf-8") as f:
    f.write("%s|%s\n" % (user, val))
print("cookie_ok len=%d" % len(val))
